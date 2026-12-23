"""Charity: leftover food from house warmings, weddings and other functions.

A donor says what is left and until when. Charities a moderator has checked are
alerted, and the first to accept collects it. The donor's address and phone
number are shown only to that charity, and are wiped once it is over.
"""

from datetime import UTC, datetime, timedelta
from typing import Annotated, Literal
from uuid import uuid4

from fastapi import APIRouter, Depends, status
from pydantic import AwareDatetime, BaseModel, Field, model_validator
from sqlalchemy import select, update
from sqlalchemy.orm import Session

from .alerts import moderators, notify
from .db import get_session
from .models import CharityRecord, FoodGiftRecord, UserRecord
from .problems import _can_moderate, _error, no_phone_number
from .ratelimit import board_limiter
from .salons import clean_phone
from .security import get_current_user, get_optional_user, require_permission
from .trust import add_audit

router = APIRouter(prefix="/api/v1")
Me = Annotated[dict, Depends(get_current_user)]
Viewer = Annotated[dict | None, Depends(get_optional_user)]
Moderator = Annotated[dict, Depends(require_permission("moderation:manage"))]
Db = Annotated[Session, Depends(get_session)]

Kind = Literal["children", "elders", "shelter", "trust", "volunteers"]
Occasion = Literal["housewarming", "wedding", "birthday", "temple", "function", "other"]
MAX_OPEN = 3
KEEP_DAYS = 30
# Cooked food does not stay safe for long, so the pickup has to be soon after cooking.
SAFE_HOURS = 6


class NewCharity(BaseModel):
    name: str = Field(max_length=100)
    kind: Kind
    town: str = Field(min_length=2, max_length=80)
    about: str = Field(max_length=500)
    phone: str = Field(max_length=20)

    @model_validator(mode="after")
    def tidy(self):
        self.name, self.about, self.town = self.name.strip(), self.about.strip(), self.town.strip()
        if len(self.name) < 4 or len(self.about) < 20:
            raise ValueError("Write the name, and say who you feed in at least 20 letters.")
        self.phone = clean_phone(self.phone, mobile=True)
        return self


class NewGift(BaseModel):
    occasion: Occasion
    food: str = Field(max_length=300)
    people: int = Field(ge=5, le=2000)
    veg: bool
    cooked_at: AwareDatetime
    pickup_by: AwareDatetime
    town: str = Field(min_length=2, max_length=80)
    address: str = Field(max_length=240)
    phone: str = Field(max_length=20)
    # The donor confirms the food is clean, covered and fit to eat.
    safe: Literal[True]

    @model_validator(mode="after")
    def tidy(self):
        self.food, self.address, self.town = self.food.strip(), self.address.strip(), self.town.strip()
        now = datetime.now(UTC)
        if len(self.food) < 3 or len(self.address) < 8:
            raise ValueError("Write what the food is and the full address.")
        if not now - timedelta(hours=SAFE_HOURS) <= self.cooked_at <= now + timedelta(days=7):
            raise ValueError("Food cooked more than 6 hours ago cannot be given. You can post up to a week ahead.")
        if not (max(now, self.cooked_at) < self.pickup_by <= self.cooked_at + timedelta(hours=SAFE_HOURS)):
            raise ValueError("The pickup time must be still to come, and within 6 hours of cooking.")
        self.phone = clean_phone(self.phone, mobile=True)
        return self


class Charity(BaseModel):
    id: str
    name: str
    kind: str
    town: str
    about: str
    phone: str
    status: str
    mine: bool


class Gift(BaseModel):
    id: str
    occasion: str
    food: str
    people: int
    veg: bool
    cooked_at: datetime
    pickup_by: datetime
    town: str
    status: str
    ended: bool
    mine: bool
    taken_by_me: bool
    # Only for the donor and the charity collecting it.
    address: str = ""
    phone: str = ""
    other_name: str = ""


class Home(BaseModel):
    charities: list[Charity]
    my_charity: Charity | None
    # Food waiting to be collected: shown to approved charities and moderators.
    waiting: list[Gift]
    mine: list[Gift]


def _aware(at: datetime) -> datetime:
    return at if at.tzinfo else at.replace(tzinfo=UTC)


def purge(session: Session) -> None:
    """Addresses and numbers go once the pickup time has passed; old rows go for good."""
    now = datetime.now(UTC)
    for g in session.scalars(select(FoodGiftRecord).where(FoodGiftRecord.pickup_by < now, FoodGiftRecord.phone != "")):
        g.address, g.phone = "", ""
    for g in session.scalars(select(FoodGiftRecord).where(FoodGiftRecord.pickup_by < now - timedelta(days=KEEP_DAYS))):
        session.delete(g)
    session.commit()


class FoodShare:
    def __init__(self, session: Session, viewer: dict | None):
        self.session = session
        self.viewer = viewer
        self.me = viewer["id"] if viewer else None

    def my_charity(self) -> CharityRecord | None:
        return self.session.scalar(select(CharityRecord).where(CharityRecord.owner_id == self.me)) if self.me else None

    def charity(self, c: CharityRecord) -> Charity:
        return Charity(**{f: getattr(c, f) for f in ("id", "name", "kind", "town", "about", "phone", "status")}, mine=c.owner_id == self.me)

    def gift(self, g: FoodGiftRecord) -> Gift:
        charity = self.my_charity()
        mine = self.me is not None and g.donor_id == self.me
        taken = charity is not None and g.charity_id == charity.id
        ended = _aware(g.pickup_by) < datetime.now(UTC)
        out = Gift(**{f: getattr(g, f) for f in ("id", "occasion", "food", "people", "veg", "town", "status")},
                   cooked_at=_aware(g.cooked_at), pickup_by=_aware(g.pickup_by), ended=ended, mine=mine, taken_by_me=taken)
        if (mine or taken) and g.status in ("open", "taken"):
            out.address, out.phone = g.address, g.phone
        if mine and g.charity_id and (other := self.session.get(CharityRecord, g.charity_id)):
            out.other_name, out.phone = other.name, other.phone
        elif taken and (donor := self.session.get(UserRecord, g.donor_id)):
            out.other_name = donor.full_name
        return out

    def home(self) -> Home:
        purge(self.session)
        mine = self.my_charity()
        charities = self.session.scalars(select(CharityRecord).where(CharityRecord.status == "approved")
                                         .order_by(CharityRecord.town, CharityRecord.name).limit(200))
        waiting: list[FoodGiftRecord] = []
        if (mine and mine.status == "approved") or _can_moderate(self.viewer):
            waiting = list(self.session.scalars(select(FoodGiftRecord).where(
                FoodGiftRecord.status == "open", FoodGiftRecord.pickup_by >= datetime.now(UTC),
                FoodGiftRecord.donor_id != self.me).order_by(FoodGiftRecord.pickup_by).limit(100)))
        own: list[FoodGiftRecord] = []
        if self.me:
            own = list(self.session.scalars(select(FoodGiftRecord).where(
                (FoodGiftRecord.donor_id == self.me) | (FoodGiftRecord.charity_id == (mine.id if mine else "-")))
                .order_by(FoodGiftRecord.pickup_by.desc()).limit(30)))
        return Home(charities=[self.charity(c) for c in charities], my_charity=self.charity(mine) if mine else None,
                    waiting=[self.gift(g) for g in waiting], mine=[self.gift(g) for g in own])

    # -- charities ----------------------------------------------------------------
    def join(self, data: NewCharity) -> Charity:
        no_phone_number(data.name)
        no_phone_number(data.about)
        c = self.my_charity()
        if c is None:
            c = CharityRecord(id=str(uuid4()), owner_id=self.me)
            self.session.add(c)
        for key, value in data.model_dump().items():
            setattr(c, key, value)
        c.status = "pending"  # Every change is checked again.
        self.session.commit()
        notify(self.session, moderators(self.session), "charity_waiting", what=c.name)
        return self.charity(c)

    def leave(self) -> None:
        if c := self.my_charity():
            release(self.session, c)
            self.session.delete(c)
            self.session.commit()

    def decide(self, charity_id: str, approve: bool) -> None:
        c = self.session.get(CharityRecord, charity_id)
        if c is None:
            raise _error(404, "charity_not_found", "This charity is not here any more.")
        c.status = "approved" if approve else "rejected"
        if not approve:
            release(self.session, c)
        add_audit(self.session, self.me, f"charity.{c.status}", "charity", c.id)
        self.session.commit()
        notify(self.session, [c.owner_id], "charity_approved" if approve else "charity_rejected", what=c.name)

    # -- food ---------------------------------------------------------------------
    def offer(self, data: NewGift) -> Gift:
        no_phone_number(data.food)
        purge(self.session)
        waiting = self.session.scalars(select(FoodGiftRecord.id).where(
            FoodGiftRecord.donor_id == self.me, FoodGiftRecord.status.in_(("open", "taken")),
            FoodGiftRecord.pickup_by >= datetime.now(UTC))).all()
        if len(waiting) >= MAX_OPEN:
            raise _error(409, "too_many_open", "Close one of your open posts first.")
        values = data.model_dump(exclude={"safe"})
        values["cooked_at"], values["pickup_by"] = data.cooked_at.astimezone(UTC), data.pickup_by.astimezone(UTC)
        g = FoodGiftRecord(id=str(uuid4()), donor_id=self.me, **values)
        self.session.add(g)
        self.session.commit()
        owners = list(self.session.scalars(select(CharityRecord.owner_id).where(
            CharityRecord.status == "approved", CharityRecord.owner_id != self.me).limit(200)))
        notify(self.session, owners, "food_offered", what=f"{g.people} people, {g.town}")
        return self.gift(g)

    def _get(self, gift_id: str) -> FoodGiftRecord:
        g = self.session.get(FoodGiftRecord, gift_id)
        if g is None:
            raise _error(404, "gift_not_found", "This post is not here any more.")
        return g

    def take(self, gift_id: str) -> Gift:
        c = self.my_charity()
        if c is None or c.status != "approved":
            raise _error(403, "not_a_charity", "Only a checked charity can accept food.")
        g = self._get(gift_id)
        if g.donor_id == self.me:
            raise _error(409, "own_post", "This is your own post.")
        # One statement, so two charities cannot both get it.
        got = self.session.execute(update(FoodGiftRecord).where(
            FoodGiftRecord.id == g.id, FoodGiftRecord.status == "open", FoodGiftRecord.pickup_by >= datetime.now(UTC))
            .values(status="taken", charity_id=c.id).execution_options(synchronize_session=False)).rowcount
        self.session.commit()
        if not got:
            raise _error(409, "already_taken", "Someone else has accepted this, or the time is over.")
        self.session.refresh(g)
        notify(self.session, [g.donor_id], "food_taken", what=c.name)
        return self.gift(g)

    def release_one(self, gift_id: str) -> Gift:
        c, g = self.my_charity(), self._get(gift_id)
        if c is None or g.charity_id != c.id or g.status != "taken":
            raise _error(403, "not_yours", "You have not accepted this.")
        g.status, g.charity_id = "open", None
        self.session.commit()
        notify(self.session, [g.donor_id], "food_released", what=c.name)
        return self.gift(g)

    def finish(self, gift_id: str, collected: bool) -> Gift:
        c, g = self.my_charity(), self._get(gift_id)
        mine, taken = g.donor_id == self.me, c is not None and g.charity_id == c.id
        if not (mine or (taken and collected)):
            raise _error(403, "not_yours", "Only the person who posted this can do that.")
        if g.status not in ("open", "taken"):
            raise _error(409, "post_closed", "This one is already closed.")
        owner = self.session.get(CharityRecord, g.charity_id) if g.charity_id else None
        g.status, g.address, g.phone = "collected" if collected else "cancelled", "", ""
        self.session.commit()
        if not collected and owner:
            notify(self.session, [owner.owner_id], "food_cancelled", what=f"{g.people} people, {g.town}")
        return self.gift(g)


def release(session: Session, c: CharityRecord) -> None:
    """Food this charity accepted goes back to waiting."""
    donors = []
    for g in session.scalars(select(FoodGiftRecord).where(FoodGiftRecord.charity_id == c.id)):
        if g.status == "taken":
            g.status = "open"
            donors.append(g.donor_id)
        g.charity_id = None
    session.flush()
    notify(session, donors, "food_released", what=c.name)


@router.get("/charity", response_model=Home)
def charity_home(viewer: Viewer, session: Db) -> Home:
    return FoodShare(session, viewer).home()


@router.put("/charity/mine", response_model=Charity, dependencies=[Depends(board_limiter)])
def join_as_charity(payload: NewCharity, user: Me, session: Db) -> Charity:
    return FoodShare(session, user).join(payload)


@router.delete("/charity/mine", status_code=status.HTTP_204_NO_CONTENT)
def leave_charity(user: Me, session: Db) -> None:
    FoodShare(session, user).leave()


@router.post("/charity/food", response_model=Gift, status_code=status.HTTP_201_CREATED, dependencies=[Depends(board_limiter)])
def offer_food(payload: NewGift, user: Me, session: Db) -> Gift:
    return FoodShare(session, user).offer(payload)


@router.post("/charity/food/{gift_id}/{action}", response_model=Gift)
def act_on_food(gift_id: str, action: Literal["take", "release", "collected", "cancel"], user: Me, session: Db) -> Gift:
    share = FoodShare(session, user)
    if action == "take":
        return share.take(gift_id)
    if action == "release":
        return share.release_one(gift_id)
    return share.finish(gift_id, action == "collected")


@router.get("/admin/charities", response_model=list[Charity])
def charities_to_check(user: Moderator, session: Db) -> list[Charity]:
    share = FoodShare(session, user)
    rows = session.scalars(select(CharityRecord).order_by(CharityRecord.status != "pending", CharityRecord.created_at).limit(200))
    return [share.charity(c) for c in rows]


@router.post("/admin/charities/{charity_id}/{action}", status_code=status.HTTP_204_NO_CONTENT)
def decide_charity(charity_id: str, action: Literal["approve", "reject"], user: Moderator, session: Db) -> None:
    FoodShare(session, user).decide(charity_id, action == "approve")
