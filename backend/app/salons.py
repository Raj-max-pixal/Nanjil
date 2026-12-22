"""Salons, shops and restaurants: directory, prices, reviews, appointments and orders.

Salons take appointments; shops and restaurants take orders to collect. Both
use the same records, told apart by ``kind``. A salon can be booked in the app only after its owner has joined, been checked
by a moderator, and added services and opening hours. Otherwise a booking would
reach nobody, so the app offers a call or a prepared message instead.
Payment always happens at the salon.
"""

import re
from collections import defaultdict
from datetime import UTC, date, datetime, timedelta
from typing import Annotated, Literal
from uuid import uuid4

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field, field_validator, model_validator
from sqlalchemy import delete, func, select
from sqlalchemy.orm import Session

from .db import get_session
from .models import (
    SalonBookingRecord,
    SalonClaimRecord,
    SalonRecord,
    SalonReviewRecord,
    SalonServiceRecord,
    SpotPhotoRecord,
    UserRecord,
)
from .ratelimit import salon_booking_limiter, salon_edit_limiter
from .salons_catalog import CATALOG
from .shops_catalog import SHOPS
from .security import get_current_user, get_optional_user, require_permission
from .trust import add_audit

IST = timedelta(hours=5, minutes=30)
SLOT_MINUTES = 30
DAYS_AHEAD = 14
NOTICE_MINUTES = 30
MAX_UPCOMING = 4
HOLDS_CHAIR = ("requested", "confirmed")
OPEN = (*HOLDS_CHAIR, "ready")
SHOP_KINDS = ("grocery", "mall", "market", "clothes", "jewellery", "electronics", "home", "books", "bakery", "food", "craft", "other")
# Places with many sellers have nobody to take one order.
VISIT_ONLY = ("mall", "market")
PICKUP_NOTICE_MINUTES = 60
PICKUP_DAYS = 7
CLOCK = r"^([01]\d|2[0-3]):[0-5]\d$"

router = APIRouter(prefix="/api/v1")
User = Annotated[dict, Depends(get_current_user)]
Moderator = Annotated[dict, Depends(require_permission("moderation:manage"))]
Db = Annotated[Session, Depends(get_session)]


def _error(code: int, key: str, message: str) -> HTTPException:
    return HTTPException(status_code=code, detail={"code": key, "message": message})


def clean_phone(value: str, mobile: bool = False) -> str:
    digits = re.sub(r"\D", "", value)
    if not mobile and re.fullmatch(r"1800\d{6,7}", digits):
        return digits
    if len(digits) == 12 and digits.startswith("91"):
        digits = digits[2:]
    if mobile or not digits.startswith("0"):
        digits = digits.lstrip("0") if mobile else digits
        if not re.fullmatch(r"[6-9]\d{9}", digits):
            raise ValueError("Enter a 10-digit mobile number.")
    elif not re.fullmatch(r"0\d{9,10}", digits):
        raise ValueError("Enter the landline with its area code, such as 04652 123456.")
    return digits


class ServiceItem(BaseModel):
    id: str = ""
    name: str = Field(min_length=2, max_length=80)
    price: int = Field(ge=0, le=200_000)
    # How long it takes at a salon. Shops leave it at 0.
    minutes: int = Field(default=0, ge=0, le=480)


class SalonSummary(BaseModel):
    id: str
    kind: str
    name: str
    area: str
    address: str
    latitude: float | None
    longitude: float | None
    phone: str
    serves: str
    hours: list[list[str] | None] | None
    hours_note: str
    rating: float
    review_count: int
    from_price: int | None
    photo_id: str | None
    bookable: bool


class SalonReview(BaseModel):
    name: str
    rating: int
    body: str
    booked_here: bool
    mine: bool
    created_at: datetime


class SalonDetail(SalonSummary):
    about: str
    website: str
    source_url: str
    joined: bool
    is_owner: bool
    services: list[ServiceItem]
    reviews: list[SalonReview]
    photo_ids: list[str]


class OwnedSalon(SalonDetail):
    status: str
    review_note: str | None
    taking_bookings: bool
    auto_confirm: bool
    chairs: int
    waiting: int


class SalonEdit(BaseModel):
    address: str = Field(min_length=5, max_length=240)
    phone: str
    serves: Literal["", "men", "women", "all"] = ""
    about: str = Field(default="", max_length=600)
    hours: list[list[str] | None] = Field(min_length=7, max_length=7)
    services: list[ServiceItem] = Field(max_length=300)
    taking_bookings: bool = False
    auto_confirm: bool = False
    chairs: int = Field(default=1, ge=1, le=20)

    @field_validator("phone")
    @classmethod
    def _phone(cls, value: str) -> str:
        return clean_phone(value)

    @field_validator("hours")
    @classmethod
    def _hours(cls, week: list) -> list:
        for day in week:
            if day is not None and not (len(day) == 2 and all(re.match(CLOCK, t) for t in day) and day[0] < day[1]):
                raise ValueError("Each open day needs an opening time and a later closing time.")
        return week

    @model_validator(mode="after")
    def _ready(self) -> "SalonEdit":
        if self.taking_bookings and (not self.services or not any(self.hours)):
            raise ValueError("Add a service and opening hours before taking bookings.")
        return self


class SalonCreate(SalonEdit):
    kind: Literal["salon", *SHOP_KINDS] = "salon"
    name: str = Field(min_length=2, max_length=120)
    area: str = Field(min_length=2, max_length=80)
    latitude: float = Field(ge=7.95, le=8.65)
    longitude: float = Field(ge=77.0, le=77.7)


class ClaimCreate(BaseModel):
    phone: str
    message: str = Field(min_length=10, max_length=400)

    @field_validator("phone")
    @classmethod
    def _phone(cls, value: str) -> str:
        return clean_phone(value, mobile=True)


class Claim(BaseModel):
    id: str
    salon_id: str
    salon_name: str
    salon_phone: str
    person: str
    username: str
    phone: str
    message: str
    status: str
    review_note: str | None
    created_at: datetime


class MySalons(BaseModel):
    salons: list[OwnedSalon]
    claims: list[Claim]


class Slot(BaseModel):
    time: str
    free: bool


class DaySlots(BaseModel):
    day: date
    closed: bool
    slots: list[Slot]


class BookingCreate(BaseModel):
    service_id: str
    day: date
    time: str = Field(pattern=CLOCK)
    name: str = Field(min_length=2, max_length=100)
    phone: str
    note: str = Field(default="", max_length=300)

    @field_validator("phone")
    @classmethod
    def _phone(cls, value: str) -> str:
        return clean_phone(value, mobile=True)


class OrderLine(BaseModel):
    id: str
    quantity: int = Field(ge=1, le=50)


class OrderCreate(BaseModel):
    items: list[OrderLine] = Field(min_length=1, max_length=40)
    day: date
    time: str = Field(pattern=CLOCK)
    name: str = Field(min_length=2, max_length=100)
    phone: str
    note: str = Field(default="", max_length=300)

    @field_validator("phone")
    @classmethod
    def _phone(cls, value: str) -> str:
        return clean_phone(value, mobile=True)


class OrderedItem(BaseModel):
    name: str
    price: int
    quantity: int


class BookingChange(BaseModel):
    status: Literal["confirmed", "ready", "declined", "cancelled", "completed", "no_show"]
    reason: str = Field(default="", max_length=200)


class SalonBooking(BaseModel):
    id: str
    kind: str
    items: list[OrderedItem]
    salon_id: str
    salon_name: str
    salon_phone: str
    address: str
    latitude: float | None
    longitude: float | None
    service_name: str
    price: int
    minutes: int
    day: date
    time: str
    customer_name: str
    customer_phone: str
    note: str
    status: str
    reason: str
    past: bool


class ReviewCreate(BaseModel):
    rating: int = Field(ge=1, le=5)
    body: str = Field(default="", max_length=800)


class Decision(BaseModel):
    approve: bool
    review_note: str | None = Field(default=None, max_length=300)


class ReviewQueue(BaseModel):
    salons: list[OwnedSalon]
    claims: list[Claim]


def seed_salons(session: Session) -> None:
    """Add listed salons. One that has an owner is never overwritten."""
    known = {r.id: r for r in session.scalars(select(SalonRecord).where(SalonRecord.id.in_([c["id"] for c in (*CATALOG, *SHOPS)])))}
    for item in (*CATALOG, *SHOPS):
        record = known.get(item["id"])
        if record is None:
            session.add(SalonRecord(**item))
        elif record.owner_id is None:
            for key, value in item.items():
                setattr(record, key, value)
    session.commit()


def now_ist() -> datetime:
    return (datetime.now(UTC) + IST).replace(tzinfo=None)


def _minute(clock: str) -> int:
    return int(clock[:2]) * 60 + int(clock[3:])


def _clock(minute: int) -> str:
    return f"{minute // 60:02d}:{minute % 60:02d}"


def _ended(b: SalonBookingRecord, now: datetime) -> bool:
    return datetime.combine(b.day, datetime.min.time()) + timedelta(minutes=b.start_minute + b.minutes) <= now


def _started(b: SalonBookingRecord, now: datetime) -> bool:
    return datetime.combine(b.day, datetime.min.time()) + timedelta(minutes=b.start_minute) <= now


class SalonRepository:
    def __init__(self, session: Session):
        self.session = session

    # -- reading ---------------------------------------------------------------
    def _facts(self, ids: list[str]) -> dict[str, dict]:
        facts: dict[str, dict] = defaultdict(lambda: {"rating": 0.0, "review_count": 0, "from_price": None, "photo_id": None})
        for salon, average, count in self.session.execute(
                select(SalonReviewRecord.salon_id, func.avg(SalonReviewRecord.rating), func.count())
                .where(SalonReviewRecord.salon_id.in_(ids)).group_by(SalonReviewRecord.salon_id)):
            facts[salon] |= {"rating": round(float(average), 1), "review_count": count}
        for salon, price in self.session.execute(
                select(SalonServiceRecord.salon_id, func.min(SalonServiceRecord.price))
                .where(SalonServiceRecord.salon_id.in_(ids)).group_by(SalonServiceRecord.salon_id)):
            facts[salon]["from_price"] = price
        for photo, target in self.session.execute(
                select(SpotPhotoRecord.id, SpotPhotoRecord.spot_id)
                .where(SpotPhotoRecord.spot_id.in_([f"salon:{i}" for i in ids]), SpotPhotoRecord.status == "approved")
                .order_by(SpotPhotoRecord.created_at)):
            facts[target[6:]]["photo_id"] = photo
        return facts

    @staticmethod
    def _summary(r: SalonRecord, facts: dict) -> dict:
        return {
            "id": r.id, "kind": r.kind, "name": r.name, "area": r.area, "address": r.address, "latitude": r.latitude,
            "longitude": r.longitude, "phone": r.phone, "serves": r.serves, "hours": r.hours,
            "hours_note": r.hours_note, **facts,
            "bookable": r.status == "approved" and r.owner_id is not None and r.taking_bookings and r.kind not in VISIT_ONLY,
        }

    def approved(self, salons: bool = True) -> list[SalonSummary]:
        rows = self.session.scalars(select(SalonRecord).where(
            SalonRecord.status == "approved", (SalonRecord.kind == "salon") == salons).order_by(SalonRecord.name)).all()
        facts = self._facts([r.id for r in rows])
        return [SalonSummary(**self._summary(r, facts[r.id])) for r in rows]

    def record(self, salon_id: str, public: bool = True) -> SalonRecord:
        r = self.session.get(SalonRecord, salon_id)
        if r is None or (public and r.status != "approved"):
            raise _error(404, "salon_not_found", "This salon is not listed.")
        return r

    def owned(self, salon_id: str, user_id: str) -> SalonRecord:
        r = self.record(salon_id, public=False)
        if r.owner_id != user_id:
            raise _error(403, "not_your_salon", "Only this salon's owner can do that.")
        return r

    def services(self, salon_id: str) -> list[ServiceItem]:
        rows = self.session.scalars(select(SalonServiceRecord).where(SalonServiceRecord.salon_id == salon_id)
                                    .order_by(SalonServiceRecord.position))
        return [ServiceItem(id=s.id, name=s.name, price=s.price, minutes=s.minutes) for s in rows]

    def _detail(self, r: SalonRecord, viewer: str | None) -> dict:
        reviews = self.session.execute(
            select(SalonReviewRecord, UserRecord.full_name)
            .join(UserRecord, UserRecord.id == SalonReviewRecord.author_id)
            .where(SalonReviewRecord.salon_id == r.id)
            .order_by(SalonReviewRecord.created_at.desc()).limit(100)).all()
        visited = set(self.session.scalars(select(SalonBookingRecord.customer_id).where(
            SalonBookingRecord.salon_id == r.id, SalonBookingRecord.status == "completed")))
        photos = self.session.scalars(
            select(SpotPhotoRecord.id).where(SpotPhotoRecord.spot_id == f"salon:{r.id}", SpotPhotoRecord.status == "approved")
            .order_by(SpotPhotoRecord.created_at.desc()).limit(30))
        return self._summary(r, self._facts([r.id])[r.id]) | {
            "about": r.about, "website": r.website, "source_url": r.source_url, "joined": r.owner_id is not None,
            "is_owner": viewer is not None and r.owner_id == viewer, "services": self.services(r.id),
            "photo_ids": list(photos),
            "reviews": [SalonReview(name=name, rating=v.rating, body=v.body, booked_here=v.author_id in visited,
                                    mine=v.author_id == viewer, created_at=v.created_at) for v, name in reviews],
        }

    def detail(self, salon_id: str, viewer: str | None) -> SalonDetail:
        return SalonDetail(**self._detail(self.record(salon_id), viewer))

    def owner_view(self, r: SalonRecord) -> OwnedSalon:
        waiting = self.session.scalar(select(func.count()).select_from(SalonBookingRecord).where(
            SalonBookingRecord.salon_id == r.id, SalonBookingRecord.status == "requested",
            SalonBookingRecord.day >= now_ist().date()))
        return OwnedSalon(**self._detail(r, r.owner_id), status=r.status, review_note=r.review_note,
                          taking_bookings=r.taking_bookings, auto_confirm=r.auto_confirm, chairs=r.chairs, waiting=waiting)

    def mine(self, user_id: str) -> MySalons:
        rows = self.session.scalars(select(SalonRecord).where(SalonRecord.owner_id == user_id).order_by(SalonRecord.name)).all()
        return MySalons(salons=[self.owner_view(r) for r in rows],
                        claims=self._claims(SalonClaimRecord.user_id == user_id, SalonClaimRecord.status != "approved"))

    # -- owners ----------------------------------------------------------------
    def _apply(self, r: SalonRecord, data: SalonEdit) -> None:
        if r.kind == "salon" and (not data.serves or any(s.minutes < 10 for s in data.services)):
            raise _error(422, "salon_details", "Say who the salon serves and how long each service takes.")
        for key in ("address", "phone", "serves", "about", "hours", "taking_bookings", "auto_confirm", "chairs"):
            setattr(r, key, getattr(data, key))
        r.hours_note = ""
        self.session.flush()
        self.session.execute(delete(SalonServiceRecord).where(SalonServiceRecord.salon_id == r.id))
        for position, item in enumerate(data.services):
            self.session.add(SalonServiceRecord(id=str(uuid4()), salon_id=r.id, name=item.name.strip(),
                                                price=item.price, minutes=item.minutes, position=position))

    def create(self, user_id: str, data: SalonCreate) -> OwnedSalon:
        if self.session.scalar(select(func.count()).select_from(SalonRecord).where(
                SalonRecord.owner_id == user_id, SalonRecord.status == "pending")) >= 3:
            raise _error(409, "too_many_pending", "You already have 3 salons waiting for a check.")
        r = SalonRecord(id=str(uuid4()), kind=data.kind, name=data.name.strip(), area=data.area.strip(), latitude=data.latitude,
                        longitude=data.longitude, owner_id=user_id, status="pending")
        self._apply(r, data)
        self.session.add(r)
        self.session.commit()
        return self.owner_view(r)

    def update(self, salon_id: str, user_id: str, data: SalonEdit) -> OwnedSalon:
        r = self.owned(salon_id, user_id)
        self._apply(r, data)
        if r.status == "rejected":
            r.status, r.review_note = "pending", None
        self.session.commit()
        return self.owner_view(r)

    def _claims(self, *where) -> list[Claim]:
        rows = self.session.execute(
            select(SalonClaimRecord, SalonRecord, UserRecord)
            .join(SalonRecord, SalonRecord.id == SalonClaimRecord.salon_id)
            .join(UserRecord, UserRecord.id == SalonClaimRecord.user_id)
            .where(*where).order_by(SalonClaimRecord.created_at))
        return [Claim(id=c.id, salon_id=s.id, salon_name=s.name, salon_phone=s.phone, person=u.full_name,
                      username=u.username, phone=c.phone, message=c.message, status=c.status,
                      review_note=c.review_note, created_at=c.created_at) for c, s, u in rows]

    def claim(self, salon_id: str, user_id: str, data: ClaimCreate) -> Claim:
        r = self.record(salon_id)
        if r.owner_id is not None:
            raise _error(409, "already_joined", "This salon already has an owner here.")
        if self.session.scalar(select(SalonClaimRecord.id).where(
                SalonClaimRecord.salon_id == salon_id, SalonClaimRecord.user_id == user_id, SalonClaimRecord.status == "pending")):
            raise _error(409, "already_asked", "You have already asked. A moderator will check it.")
        c = SalonClaimRecord(id=str(uuid4()), salon_id=salon_id, user_id=user_id, phone=data.phone, message=data.message.strip())
        self.session.add(c)
        self.session.commit()
        return self._claims(SalonClaimRecord.id == c.id)[0]

    # -- moderators --------------------------------------------------------------
    def queue(self) -> ReviewQueue:
        rows = self.session.scalars(select(SalonRecord).where(SalonRecord.status == "pending").order_by(SalonRecord.created_at)).all()
        return ReviewQueue(salons=[self.owner_view(r) for r in rows], claims=self._claims(SalonClaimRecord.status == "pending"))

    def _reason(self, data: Decision) -> None:
        if not data.approve and not (data.review_note or "").strip():
            raise _error(422, "reason_required", "Say why, so the person can fix it.")

    def decide_salon(self, salon_id: str, moderator: str, data: Decision) -> None:
        """Approve a new salon, or take a live one down."""
        self._reason(data)
        r = self.record(salon_id, public=False)
        if r.status == "rejected" or (data.approve and r.status == "approved"):
            raise _error(409, "already_decided", "This salon has already been checked.")
        r.status = "approved" if data.approve else "rejected"
        r.review_note = data.review_note
        add_audit(self.session, moderator, f"salon.{r.status}", "salon", r.id, {"name": r.name})
        self.session.commit()

    def decide_claim(self, claim_id: str, moderator: str, data: Decision) -> None:
        self._reason(data)
        c = self.session.get(SalonClaimRecord, claim_id)
        if c is None or c.status != "pending":
            raise _error(409, "already_decided", "This request has already been checked.")
        r = self.record(c.salon_id, public=False)
        if data.approve:
            if r.owner_id is not None:
                raise _error(409, "already_joined", "This salon already has an owner here.")
            r.owner_id = c.user_id
        c.status = "approved" if data.approve else "rejected"
        c.review_note = data.review_note
        add_audit(self.session, moderator, f"salon_claim.{c.status}", "salon", r.id, {"user": c.user_id})
        self.session.commit()

    # -- appointments ------------------------------------------------------------
    def _service(self, salon_id: str, service_id: str) -> SalonServiceRecord:
        s = self.session.get(SalonServiceRecord, service_id)
        if s is None or s.salon_id != salon_id:
            raise _error(409, "service_changed", "The salon changed its price list. Open the salon again.")
        return s

    def slots(self, r: SalonRecord, minutes: int, day: date) -> DaySlots:
        now = now_ist()
        hours = r.hours[day.weekday()] if r.hours else None
        if hours is None or not now.date() <= day <= now.date() + timedelta(days=DAYS_AHEAD):
            return DaySlots(day=day, closed=True, slots=[])
        opens, closes = _minute(hours[0]), _minute(hours[1])
        taken = self.session.execute(select(SalonBookingRecord.start_minute, SalonBookingRecord.minutes).where(
            SalonBookingRecord.salon_id == r.id, SalonBookingRecord.day == day,
            SalonBookingRecord.status.in_(HOLDS_CHAIR))).all()
        earliest = now.hour * 60 + now.minute + NOTICE_MINUTES if day == now.date() else 0
        slots = []
        for start in range(opens, closes - minutes + 1, SLOT_MINUTES):
            end = start + minutes
            # The busiest moment inside this appointment decides.
            moments = [start, *(b for b, _ in taken if start < b < end)]
            busiest = max(sum(b <= m < b + n for b, n in taken) for m in moments)
            slots.append(Slot(time=_clock(start), free=start >= earliest and busiest < r.chairs))
        return DaySlots(day=day, closed=False, slots=slots)

    def book(self, salon_id: str, user_id: str, data: BookingCreate) -> SalonBooking:
        # The lock makes two people booking the last chair wait for each other.
        r = self.session.scalar(select(SalonRecord).where(SalonRecord.id == salon_id).with_for_update())
        if r is None or r.status != "approved":
            raise _error(404, "salon_not_found", "This salon is not listed.")
        if r.owner_id is None or not r.taking_bookings or r.kind != "salon":
            raise _error(409, "not_bookable", "This salon does not take bookings in the app right now.")
        service = self._service(salon_id, data.service_id)
        if not any(s.free and s.time == data.time for s in self.slots(r, service.minutes, data.day).slots):
            raise _error(409, "slot_taken", "That time is no longer free. Choose another.")
        self._check_upcoming(user_id)
        b = SalonBookingRecord(
            id=str(uuid4()), salon_id=salon_id, customer_id=user_id, service_name=service.name, price=service.price,
            minutes=service.minutes, day=data.day, start_minute=_minute(data.time), customer_name=data.name.strip(),
            phone=data.phone, note=data.note.strip(), status="confirmed" if r.auto_confirm else "requested")
        self.session.add(b)
        self.session.commit()
        return self._booking(b, r)

    def _check_upcoming(self, user_id: str) -> None:
        upcoming = self.session.scalar(select(func.count()).select_from(SalonBookingRecord).where(
            SalonBookingRecord.customer_id == user_id, SalonBookingRecord.status.in_(OPEN),
            SalonBookingRecord.day >= now_ist().date()))
        if upcoming >= MAX_UPCOMING:
            raise _error(409, "too_many_bookings", f"You already have {MAX_UPCOMING} upcoming bookings or orders. Cancel one first.")

    def order(self, shop_id: str, user_id: str, data: OrderCreate) -> SalonBooking:
        """An order to collect and pay for at the shop. Prices are the shop's, never the customer's."""
        r = self.record(shop_id)
        if r.owner_id is None or not r.taking_bookings or r.kind == "salon" or r.kind in VISIT_ONLY:
            raise _error(409, "not_orderable", "This shop does not take orders in the app right now.")
        now, hours = now_ist(), r.hours[data.day.weekday()] if r.hours else None
        when = datetime.combine(data.day, datetime.min.time()) + timedelta(minutes=_minute(data.time))
        if hours is None or not hours[0] <= data.time < hours[1]:
            raise _error(409, "shop_closed", "The shop is closed at that time. Choose another.")
        if when < now + timedelta(minutes=PICKUP_NOTICE_MINUTES) or data.day > now.date() + timedelta(days=PICKUP_DAYS):
            raise _error(409, "bad_time", "Choose a time at least an hour from now and within a week.")
        self._check_upcoming(user_id)
        sold = {s.id: s for s in self.services(shop_id)}
        wanted: dict[str, int] = defaultdict(int)
        for line in data.items:
            if line.id not in sold:
                raise _error(409, "items_changed", "The shop changed its price list. Open the shop again.")
            wanted[line.id] += line.quantity
        items = [{"name": sold[i].name, "price": sold[i].price, "quantity": n} for i, n in wanted.items()]
        summary = ", ".join(f"{i['name']} ×{i['quantity']}" for i in items)
        b = SalonBookingRecord(
            id=str(uuid4()), salon_id=shop_id, customer_id=user_id, items=items, minutes=0,
            service_name=summary if len(summary) <= 80 else summary[:79] + "…",
            price=sum(i["price"] * i["quantity"] for i in items), day=data.day, start_minute=_minute(data.time),
            customer_name=data.name.strip(), phone=data.phone, note=data.note.strip(),
            status="confirmed" if r.auto_confirm else "requested")
        self.session.add(b)
        self.session.commit()
        return self._booking(b, r)

    @staticmethod
    def _booking(b: SalonBookingRecord, r: SalonRecord) -> SalonBooking:
        return SalonBooking(
            id=b.id, kind=r.kind, items=b.items or [], salon_id=r.id, salon_name=r.name, salon_phone=r.phone, address=r.address, latitude=r.latitude,
            longitude=r.longitude, service_name=b.service_name, price=b.price, minutes=b.minutes, day=b.day,
            time=_clock(b.start_minute), customer_name=b.customer_name, customer_phone=b.phone, note=b.note,
            status=b.status, reason=b.reason,
            # An order can be collected until the end of its day.
            past=b.day < now_ist().date() if b.items else _ended(b, now_ist()))

    def bookings(self, *where) -> list[SalonBooking]:
        rows = self.session.execute(
            select(SalonBookingRecord, SalonRecord).join(SalonRecord, SalonRecord.id == SalonBookingRecord.salon_id)
            .where(*where).order_by(SalonBookingRecord.day.desc(), SalonBookingRecord.start_minute.desc()).limit(200))
        return [self._booking(b, r) for b, r in rows]

    def change(self, booking_id: str, user_id: str, data: BookingChange) -> SalonBooking:
        b = self.session.get(SalonBookingRecord, booking_id)
        r = self.session.get(SalonRecord, b.salon_id) if b else None
        if b is None or r is None or user_id not in (b.customer_id, r.owner_id):
            raise _error(404, "booking_not_found", "This booking was not found.")
        now = now_ist()
        owner, customer = user_id == r.owner_id, user_id == b.customer_id
        if b.items:
            open_day = b.day >= now.date()
            allowed = (
                (data.status == "cancelled" and b.status in (OPEN if owner else HOLDS_CHAIR) and open_day)
                or (owner and data.status in ("confirmed", "declined") and b.status == "requested" and open_day)
                or (owner and data.status == "ready" and b.status in HOLDS_CHAIR and open_day)
                or (owner and data.status in ("completed", "no_show") and b.status in ("confirmed", "ready")))
        else:
            allowed = data.status != "ready" and (
                (data.status == "cancelled" and b.status in HOLDS_CHAIR and not _started(b, now) and (customer or owner))
                or (owner and data.status in ("confirmed", "declined") and b.status == "requested" and not _started(b, now))
                or (owner and data.status in ("completed", "no_show") and b.status == "confirmed" and _started(b, now)))
        if not allowed:
            raise _error(409, "not_allowed", "This booking can no longer be changed that way.")
        if owner and not customer and data.status in ("declined", "cancelled") and not data.reason.strip():
            raise _error(422, "reason_required", "Tell the customer why.")
        b.status, b.reason = data.status, data.reason.strip()
        self.session.commit()
        return self._booking(b, r)

    # -- reviews -----------------------------------------------------------------
    def review(self, salon_id: str, user_id: str, data: ReviewCreate) -> SalonDetail:
        r = self.record(salon_id)
        if r.owner_id == user_id:
            raise _error(403, "own_salon", "You cannot review your own salon.")
        self.session.merge(SalonReviewRecord(salon_id=salon_id, author_id=user_id, rating=data.rating,
                                             body=data.body.strip(), created_at=datetime.now(UTC)))
        self.session.commit()
        return self.detail(salon_id, user_id)


@router.get("/salons", response_model=list[SalonSummary])
def list_salons(session: Db) -> list[SalonSummary]:
    return SalonRepository(session).approved()


@router.get("/shops", response_model=list[SalonSummary])
def list_shops(session: Db) -> list[SalonSummary]:
    return SalonRepository(session).approved(salons=False)


@router.post("/salons/{shop_id}/orders", response_model=SalonBooking, status_code=status.HTTP_201_CREATED, dependencies=[Depends(salon_booking_limiter)])
def order_from_shop(shop_id: str, payload: OrderCreate, user: User, session: Db) -> SalonBooking:
    return SalonRepository(session).order(shop_id, user["id"], payload)


@router.post("/salons", response_model=OwnedSalon, status_code=status.HTTP_201_CREATED, dependencies=[Depends(salon_edit_limiter)])
def add_salon(payload: SalonCreate, user: User, session: Db) -> OwnedSalon:
    return SalonRepository(session).create(user["id"], payload)


@router.get("/salons/mine", response_model=MySalons)
def my_salons(user: User, session: Db) -> MySalons:
    return SalonRepository(session).mine(user["id"])


@router.get("/salons/{salon_id}", response_model=SalonDetail)
def get_salon(salon_id: str, viewer: Annotated[dict | None, Depends(get_optional_user)], session: Db) -> SalonDetail:
    return SalonRepository(session).detail(salon_id, viewer["id"] if viewer else None)


@router.put("/salons/{salon_id}", response_model=OwnedSalon, dependencies=[Depends(salon_edit_limiter)])
def edit_salon(salon_id: str, payload: SalonEdit, user: User, session: Db) -> OwnedSalon:
    return SalonRepository(session).update(salon_id, user["id"], payload)


@router.post("/salons/{salon_id}/claim", response_model=Claim, status_code=status.HTTP_201_CREATED, dependencies=[Depends(salon_edit_limiter)])
def claim_salon(salon_id: str, payload: ClaimCreate, user: User, session: Db) -> Claim:
    return SalonRepository(session).claim(salon_id, user["id"], payload)


@router.get("/salons/{salon_id}/slots", response_model=DaySlots)
def salon_slots(salon_id: str, service_id: str, day: date, session: Db) -> DaySlots:
    repo = SalonRepository(session)
    return repo.slots(repo.record(salon_id), repo._service(salon_id, service_id).minutes, day)


@router.post("/salons/{salon_id}/bookings", response_model=SalonBooking, status_code=status.HTTP_201_CREATED, dependencies=[Depends(salon_booking_limiter)])
def book_salon(salon_id: str, payload: BookingCreate, user: User, session: Db) -> SalonBooking:
    return SalonRepository(session).book(salon_id, user["id"], payload)


@router.get("/salons/{salon_id}/bookings", response_model=list[SalonBooking])
def salon_diary(salon_id: str, user: User, session: Db) -> list[SalonBooking]:
    repo = SalonRepository(session)
    repo.owned(salon_id, user["id"])
    return repo.bookings(SalonBookingRecord.salon_id == salon_id)


@router.post("/salons/{salon_id}/reviews", response_model=SalonDetail, dependencies=[Depends(salon_edit_limiter)])
def review_salon(salon_id: str, payload: ReviewCreate, user: User, session: Db) -> SalonDetail:
    return SalonRepository(session).review(salon_id, user["id"], payload)


@router.delete("/salons/{salon_id}/reviews/mine", status_code=status.HTTP_204_NO_CONTENT)
def delete_review(salon_id: str, user: User, session: Db) -> None:
    session.execute(delete(SalonReviewRecord).where(
        SalonReviewRecord.salon_id == salon_id, SalonReviewRecord.author_id == user["id"]))
    session.commit()


@router.get("/salon-bookings", response_model=list[SalonBooking])
def my_salon_bookings(user: User, session: Db) -> list[SalonBooking]:
    return SalonRepository(session).bookings(SalonBookingRecord.customer_id == user["id"])


@router.patch("/salon-bookings/{booking_id}", response_model=SalonBooking)
def change_salon_booking(booking_id: str, payload: BookingChange, user: User, session: Db) -> SalonBooking:
    return SalonRepository(session).change(booking_id, user["id"], payload)


@router.get("/admin/salons/pending", response_model=ReviewQueue)
def pending_salons(_: Moderator, session: Db) -> ReviewQueue:
    return SalonRepository(session).queue()


@router.post("/admin/salons/{salon_id}/decision", status_code=status.HTTP_204_NO_CONTENT)
def decide_salon(salon_id: str, payload: Decision, user: Moderator, session: Db) -> None:
    SalonRepository(session).decide_salon(salon_id, user["id"], payload)


@router.post("/admin/salon-claims/{claim_id}/decision", status_code=status.HTTP_204_NO_CONTENT)
def decide_claim(claim_id: str, payload: Decision, user: Moderator, session: Db) -> None:
    SalonRepository(session).decide_claim(claim_id, user["id"], payload)
