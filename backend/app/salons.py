"""Salons, shops and restaurants: directory, prices, reviews, appointments and orders.

Salons take appointments, shops and home cooks take orders to collect, and
stays and vehicles are booked by date. All use the same records, told apart by
``kind``. A place can be booked in the app only after its owner has joined, been
checked by a moderator, and added prices and hours. Otherwise a booking would
reach nobody, so the app offers a call or a prepared message instead.
Payment always happens at the place.

A home cook's address and phone number stay private until an order is accepted.
"""

import re
from collections import defaultdict
from datetime import UTC, date, datetime, timedelta
from typing import Annotated, Literal
from urllib.parse import urlsplit
from uuid import uuid4

from fastapi import APIRouter, Depends, HTTPException, Query, status
from pydantic import BaseModel, Field, field_validator, model_validator
from sqlalchemy import delete, func, or_, select
from sqlalchemy.orm import Session

from .alerts import moderators, notify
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
from .education_catalog import EDUCATION
from .salons_catalog import CATALOG
from .shops_catalog import SHOPS
from .travel_catalog import TRAVEL
from .security import get_current_user, get_optional_user, require_permission
from .trust import add_audit

IST = timedelta(hours=5, minutes=30)
SLOT_MINUTES = 30
DAYS_AHEAD = 14
NOTICE_MINUTES = 30
MAX_UPCOMING = 4
HOLDS_CHAIR = ("requested", "confirmed")
OPEN = (*HOLDS_CHAIR, "ready")
SHOP_KINDS = ("grocery", "mall", "market", "clothes", "jewellery", "electronics", "home", "books", "bakery", "food", "craft",
              "print", "laundry", "tailor", "repair", "garage", "medical", "optical", "photo", "tuition", "gym", "pet", "courier", "water", "theatre", "games", "hospital", "park", "other")
# Places with many sellers have nobody to take one order. Medicines need a
# prescription checked in person, and classes and gyms have nothing to collect.
VISIT_ONLY = ("mall", "market", "medical", "tuition", "gym", "theatre", "games", "hospital", "park", "school", "college")
MAX_QUANTITY = 50
MAX_COPIES = 1000
# Booked by date: rooms by the night, vehicles by the day, or a package.
RENT_KINDS = ("stay", "vehicle")
HOME = "homefood"
PRICE_KINDS = {"food": ("food", "bakery", HOME), "grocery": ("grocery", "mall", "market")}
EDUCATION_KINDS = ("school", "college")
STREAMS = {"school": ("govt", "state", "matric", "cbse", "icse", "other"), "college": ("engineering", "arts", "medical", "polytechnic", "other")}
# Where each social page must live, so a link always goes where its button says.
SOCIAL = {"facebook": ("facebook.com", "fb.com"), "instagram": ("instagram.com",), "youtube": ("youtube.com", "youtu.be"),
          "linkedin": ("linkedin.com",), "x": ("x.com", "twitter.com"), "whatsapp": ("wa.me", "whatsapp.com")}
FACTS = ("status", "quality", "courses", "admission", "fees", "results", "placement", "training", "events", "facilities", "benefits", "after")
MAX_RENT_DAYS = 30
RENT_AHEAD = 180
PICKUP_NOTICE_MINUTES = 60
HOME_NOTICE_MINUTES = 30
PICKUP_DAYS = 7
CLOCK = r"^([01]\d|2[0-3]):[0-5]\d$"

router = APIRouter(prefix="/api/v1")
User = Annotated[dict, Depends(get_current_user)]
Moderator = Annotated[dict, Depends(require_permission("moderation:manage"))]
Db = Annotated[Session, Depends(get_session)]


def _error(code: int, key: str, message: str) -> HTTPException:
    return HTTPException(status_code=code, detail={"code": key, "message": message})


def clean_link(value: str, hosts: tuple[str, ...] = ()) -> str:
    """A plain https address, on one of the hosts when they are given."""
    value = value.strip()
    if not value:
        return ""
    parts = urlsplit(value if "://" in value else f"https://{value}")
    host = (parts.hostname or "").removeprefix("www.").removeprefix("m.")
    if (parts.scheme not in ("http", "https") or "." not in host or parts.username or parts.port or len(value) > 300
            or re.search(r"[\s<>\"']", value) or (hosts and not any(host == h or host.endswith(f".{h}") for h in hosts))
            or (hosts and len(parts.path.strip("/") + parts.query) < 2)):
        raise ValueError("Paste the full link to your own page.")
    return parts._replace(scheme="https", netloc=parts.hostname).geturl() if hosts else parts.geturl()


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
    price: int = Field(ge=0, le=5_000_000)
    details: str = Field(default="", max_length=240)
    unit: Literal["", "night", "day", "package"] = ""
    days: int = Field(default=1, ge=1, le=MAX_RENT_DAYS)
    stock: int | None = Field(default=None, ge=0, le=500)
    food: Literal["", "veg", "egg", "nonveg"] = ""
    for_day: date | None = None
    photo_id: str | None = None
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
    # Only for schools and colleges.
    facts: dict = {}


class SalonReview(BaseModel):
    name: str
    rating: int
    role: str
    body: str
    booked_here: bool
    mine: bool
    created_at: datetime


class SalonDetail(SalonSummary):
    about: str
    fssai: str
    prices_from: date | None
    website: str
    source_url: str
    joined: bool
    is_owner: bool
    services: list[ServiceItem]
    reviews: list[SalonReview]
    photo_ids: list[str]
    # What each photo shows, in the words of the person who shared it.
    photo_notes: dict[str, str]
    links: dict[str, str]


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
    fssai: str = Field(default="", pattern=r"^(\d{14})?$")
    # None leaves them as they are, for older copies of the app.
    links: dict[str, str] | None = None
    website: str | None = None
    stream: str = Field(default="", max_length=12)
    facts: dict[str, str] | None = None

    @field_validator("links")
    @classmethod
    def _links(cls, value: dict | None) -> dict | None:
        if value is None:
            return None
        if set(value) - set(SOCIAL):
            raise ValueError("That kind of link is not supported.")
        cleaned = {name: clean_link(link, SOCIAL[name]) for name, link in value.items()}
        return {name: link for name, link in cleaned.items() if link}

    @field_validator("website")
    @classmethod
    def _website(cls, value: str | None) -> str | None:
        return None if value is None else clean_link(value)

    @field_validator("facts")
    @classmethod
    def _facts(cls, value: dict | None) -> dict | None:
        if value is None:
            return None
        if set(value) - set(FACTS) or any(len(v) > 600 for v in value.values()):
            raise ValueError("Keep each part under 600 letters.")
        return {k: v.strip() for k, v in value.items() if v.strip()}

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
    kind: Literal["salon", *SHOP_KINDS, *RENT_KINDS, *EDUCATION_KINDS, HOME] = "salon"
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
    quantity: int = Field(ge=1, le=1000)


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


class RentCreate(BaseModel):
    item_id: str
    start: date
    end: date
    units: int = Field(default=1, ge=1, le=20)
    time: str = Field(pattern=CLOCK)
    name: str = Field(min_length=2, max_length=100)
    phone: str
    note: str = Field(default="", max_length=300)

    @field_validator("phone")
    @classmethod
    def _phone(cls, value: str) -> str:
        return clean_phone(value, mobile=True)


class Quote(BaseModel):
    end: date
    days: int
    price: int
    free: int


class Price(BaseModel):
    item: str
    price: int
    details: str
    shop_id: str
    shop: str
    area: str
    kind: str


class Dish(BaseModel):
    """Something a home cook is making, without where they live."""

    id: str
    name: str
    price: int
    details: str
    food: str
    day: date
    left: int
    photo_id: str | None
    cook_id: str
    cook: str
    area: str
    latitude: float | None
    longitude: float | None
    rating: float
    review_count: int
    hours: list[str]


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
    units: int
    day: date
    end_day: date | None
    time: str
    customer_name: str
    customer_phone: str
    note: str
    status: str
    reason: str
    past: bool


class ReviewCreate(BaseModel):
    rating: int = Field(ge=1, le=5)
    role: Literal["", "student", "parent", "alumni", "staff"] = ""
    body: str = Field(default="", max_length=800)


class Decision(BaseModel):
    approve: bool
    review_note: str | None = Field(default=None, max_length=300)


class ReviewQueue(BaseModel):
    salons: list[OwnedSalon]
    claims: list[Claim]


def seed_salons(session: Session) -> None:
    """Add listed salons. One that has an owner is never overwritten."""
    everything = (*CATALOG, *SHOPS, *TRAVEL, *EDUCATION)
    known = {r.id: r for r in session.scalars(select(SalonRecord).where(SalonRecord.id.in_([c["id"] for c in everything])))}
    for item in everything:
        record = known.get(item["id"])
        if record is not None and record.owner_id is not None:
            continue
        if record is None:
            record = SalonRecord(id=item["id"])
            session.add(record)
        for key, value in item.items():
            if key != "services":
                setattr(record, key, value)
        if "services" in item:
            session.flush()
            session.execute(delete(SalonServiceRecord).where(SalonServiceRecord.salon_id == record.id))
            for i, service in enumerate(item["services"]):
                session.add(SalonServiceRecord(id=f"{item['id']}-{i}", salon_id=record.id, position=i, **service))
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


def _when(day: date, start: int, end: date | None = None) -> str:
    text = f"{day:%d %b}".lstrip("0")
    if end:
        return text + " to " + f"{end:%d %b}".lstrip("0")
    hour = start // 60
    return f"{text}, {hour % 12 or 12}:{start % 60:02d} {'am' if hour < 12 else 'pm'}"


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
    def _summary(r: SalonRecord, facts: dict, private: bool = False) -> dict:
        hide = r.kind == HOME and not private
        return {
            "id": r.id, "kind": r.kind, "name": r.name, "area": r.area, "address": "" if hide else r.address,
            # About a kilometre: enough to see who is near, not which house.
            "latitude": round(r.latitude, 2) if hide and r.latitude else r.latitude,
            "longitude": round(r.longitude, 2) if hide and r.longitude else r.longitude,
            "phone": "" if hide else r.phone, "serves": r.serves, "hours": r.hours,
            "hours_note": r.hours_note, **facts,
            "facts": r.facts if r.kind in EDUCATION_KINDS else {},
            "bookable": r.status == "approved" and r.owner_id is not None and r.taking_bookings and r.kind not in VISIT_ONLY,
        }

    def approved(self, kinds: tuple[str, ...] = ("salon",)) -> list[SalonSummary]:
        rows = self.session.scalars(select(SalonRecord).where(
            SalonRecord.status == "approved", SalonRecord.kind.in_(kinds)).order_by(SalonRecord.name)).all()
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
        rows = rows.all()
        photos = dict(self.session.execute(
            select(SpotPhotoRecord.spot_id, SpotPhotoRecord.id)
            .where(SpotPhotoRecord.spot_id.in_([f"item:{s.id}" for s in rows]), SpotPhotoRecord.status == "approved")
            .order_by(SpotPhotoRecord.created_at)).all())
        return [ServiceItem(id=s.id, name=s.name, price=s.price, minutes=s.minutes, details=s.details, unit=s.unit, days=s.days,
                            stock=s.stock, food=s.food, for_day=s.for_day, photo_id=photos.get(f"item:{s.id}")) for s in rows]

    def prices(self, words: str, group: str) -> list[Price]:
        """The same thing across the shops that list it, cheapest first. Only prices the owners wrote."""
        wanted = f"%{words.strip().lower().replace('%', '').replace('_', '')}%"
        rows = self.session.execute(
            select(SalonServiceRecord, SalonRecord).join(SalonRecord, SalonRecord.id == SalonServiceRecord.salon_id)
            .where(SalonRecord.status == "approved", SalonRecord.owner_id.is_not(None), SalonRecord.kind.in_(PRICE_KINDS[group]),
                   func.lower(SalonServiceRecord.name).like(wanted),
                   or_(SalonServiceRecord.stock.is_(None), SalonServiceRecord.stock > 0),
                   or_(SalonServiceRecord.for_day.is_(None), SalonServiceRecord.for_day >= now_ist().date()))
            .order_by(SalonServiceRecord.price, SalonServiceRecord.name).limit(60)).all()
        return [Price(item=s.name, price=s.price, details=s.details, shop_id=r.id, shop=r.name, area=r.area, kind=r.kind) for s, r in rows]

    def dishes(self) -> list[Dish]:
        """What home cooks still have, from today on, soonest first."""
        now = now_ist()
        rows = self.session.execute(
            select(SalonServiceRecord, SalonRecord).join(SalonRecord, SalonRecord.id == SalonServiceRecord.salon_id)
            .where(SalonRecord.kind == HOME, SalonRecord.status == "approved", SalonRecord.taking_bookings.is_(True),
                   SalonRecord.owner_id.is_not(None), SalonServiceRecord.for_day >= now.date(), SalonServiceRecord.stock > 0)
            .order_by(SalonServiceRecord.for_day, SalonServiceRecord.name).limit(200)).all()
        cooks = {r.id: r for _, r in rows}
        facts = self._facts(list(cooks))
        items = {i.id: i for cook in cooks for i in self.services(cook)}
        found = []
        for s, r in rows:
            hours = r.hours[s.for_day.weekday()] if r.hours else None
            if hours is None or (s.for_day == now.date() and hours[1] <= _clock(now.hour * 60 + now.minute)):
                continue
            where = self._summary(r, {})
            found.append(Dish(id=s.id, name=s.name, price=s.price, details=s.details, food=s.food, day=s.for_day, left=s.stock,
                              photo_id=items[s.id].photo_id, cook_id=r.id, cook=r.name, area=r.area, latitude=where["latitude"],
                              longitude=where["longitude"], rating=facts[r.id]["rating"],
                              review_count=facts[r.id]["review_count"], hours=hours))
        return found

    def _detail(self, r: SalonRecord, viewer: str | None) -> dict:
        reviews = self.session.execute(
            select(SalonReviewRecord, UserRecord.full_name)
            .join(UserRecord, UserRecord.id == SalonReviewRecord.author_id)
            .where(SalonReviewRecord.salon_id == r.id)
            .order_by(SalonReviewRecord.created_at.desc()).limit(100)).all()
        visited = set(self.session.scalars(select(SalonBookingRecord.customer_id).where(
            SalonBookingRecord.salon_id == r.id, SalonBookingRecord.status == "completed")))
        photos = self.session.execute(
            select(SpotPhotoRecord.id, SpotPhotoRecord.caption).where(SpotPhotoRecord.spot_id == f"salon:{r.id}", SpotPhotoRecord.status == "approved")
            .order_by(SpotPhotoRecord.created_at.desc()).limit(30)).all()
        return self._summary(r, self._facts([r.id])[r.id], private=viewer is not None and viewer == r.owner_id) | {
            "about": r.about, "fssai": r.fssai, "prices_from": r.prices_from, "website": r.website, "source_url": r.source_url, "joined": r.owner_id is not None,
            "is_owner": viewer is not None and r.owner_id == viewer, "services": self.services(r.id),
            "photo_ids": [i for i, _ in photos], "photo_notes": {i: note for i, note in photos if note},
            "links": {} if r.kind == HOME else r.links,
            "reviews": [SalonReview(name=name, rating=v.rating, role=v.role, body=v.body, booked_here=v.author_id in visited,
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
        units = {"stay": ("night", "package"), "vehicle": ("day", "package")}.get(r.kind)
        if units and any(s.unit not in units or not s.stock for s in data.services):
            raise _error(422, "rent_details", "Say what each price is for and how many you have.")
        if r.kind == HOME:
            if data.taking_bookings and not data.fssai:
                raise _error(422, "fssai_needed", "Add your 14-digit FSSAI number before you sell food.")
            if any(not s.food or s.for_day is None or s.stock is None or len(s.details.strip()) < 3 for s in data.services):
                raise _error(422, "food_details", "Each dish needs its main ingredients, veg or non-veg, the day and how many portions.")
        for key in ("address", "phone", "serves", "about", "hours", "taking_bookings", "auto_confirm", "chairs", "fssai"):
            setattr(r, key, getattr(data, key))
        r.hours_note, r.prices_from = "", None
        if data.links is not None and r.kind != HOME:
            r.links = data.links
        if data.website is not None and r.kind != HOME:
            r.website = data.website
        if data.facts is not None and r.kind in EDUCATION_KINDS:
            stream = data.stream or r.facts.get("stream", "other") if r.facts else data.stream
            if stream not in STREAMS[r.kind]:
                raise _error(422, "stream_needed", "Choose the board or type.")
            # Now in the institution's own words, so the old sources no longer apply.
            same = r.facts.get("items") == data.facts if r.facts else False
            r.facts = {"stream": stream, "items": data.facts, "sources": r.facts["sources"] if same else []}
        self.session.flush()
        # An item keeps its id, so its photo and its bookings stay attached.
        old = {s.id: s for s in self.session.scalars(select(SalonServiceRecord).where(SalonServiceRecord.salon_id == r.id))}
        for position, item in enumerate(data.services):
            record = old.pop(item.id, None)
            if record is None:
                record = SalonServiceRecord(id=str(uuid4()), salon_id=r.id)
                self.session.add(record)
            for key in ("price", "minutes", "unit", "days", "stock", "food", "for_day"):
                setattr(record, key, getattr(item, key))
            record.name, record.details, record.position = item.name.strip(), item.details.strip(), position
        for record in old.values():
            self.session.delete(record)

    def create(self, user_id: str, data: SalonCreate) -> OwnedSalon:
        if self.session.scalar(select(func.count()).select_from(SalonRecord).where(
                SalonRecord.owner_id == user_id, SalonRecord.status == "pending")) >= 3:
            raise _error(409, "too_many_pending", "You already have 3 salons waiting for a check.")
        r = SalonRecord(id=str(uuid4()), kind=data.kind, name=data.name.strip(), area=data.area.strip(), latitude=data.latitude,
                        longitude=data.longitude, owner_id=user_id, status="pending")
        self._apply(r, data)
        self.session.add(r)
        self.session.commit()
        notify(self.session, moderators(self.session), "check_waiting", place=r.name)
        return self.owner_view(r)

    def update(self, salon_id: str, user_id: str, data: SalonEdit) -> OwnedSalon:
        r = self.owned(salon_id, user_id)
        number = r.fssai
        self._apply(r, data)
        # A new food safety number is checked by a person before anything is sold.
        if r.status == "rejected" or (r.kind == HOME and r.fssai != number):
            r.status, r.review_note = "pending", None
            self.session.commit()
            notify(self.session, moderators(self.session), "check_waiting", place=r.name)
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
        notify(self.session, moderators(self.session), "check_waiting", place=r.name)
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
        notify(self.session, [r.owner_id], f"place_{r.status}", place=r.name, reason=r.review_note or "")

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
        notify(self.session, [c.user_id], f"claim_{c.status}", place=r.name, reason=c.review_note or "")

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
        return self._made(b, r, "new_booking")

    def _made(self, b: SalonBookingRecord, r: SalonRecord, code: str) -> SalonBooking:
        self.session.add(b)
        self.session.commit()
        made = self._booking(b, r)
        notify(self.session, [r.owner_id], code, what=b.service_name, when=_when(b.day, b.start_minute, b.end_day), place=r.name)
        return made

    # -- stays and rentals -------------------------------------------------------
    def _rentable(self, r: SalonRecord, item_id: str) -> SalonServiceRecord:
        if r.owner_id is None or not r.taking_bookings or r.kind not in RENT_KINDS:
            raise _error(409, "not_bookable", "This place does not take bookings in the app right now.")
        return self._service(r.id, item_id)

    def quote(self, r: SalonRecord, item: SalonServiceRecord, start: date, end: date, units: int) -> Quote:
        """The price from the owner's own list, and how many are free for every day of it."""
        today = now_ist().date()
        if item.unit == "package":
            end = start + timedelta(days=item.days)
        days = (end - start).days
        if start < today or start > today + timedelta(days=RENT_AHEAD) or not 1 <= days <= MAX_RENT_DAYS:
            raise _error(409, "bad_dates", f"Choose dates from today, for up to {MAX_RENT_DAYS} days.")
        taken = self.session.execute(select(SalonBookingRecord.day, SalonBookingRecord.end_day, SalonBookingRecord.units).where(
            SalonBookingRecord.item_id == item.id, SalonBookingRecord.status.in_(HOLDS_CHAIR),
            SalonBookingRecord.day < end, SalonBookingRecord.end_day > start)).all()
        busiest = max(sum(n for a, b, n in taken if a <= d < b) for d in (start + timedelta(days=i) for i in range(days)))
        price = item.price * units * (1 if item.unit == "package" else days)
        return Quote(end=end, days=days, price=price, free=max(0, (item.stock or 0) - busiest))

    def rent(self, place_id: str, user_id: str, data: RentCreate) -> SalonBooking:
        r = self.session.scalar(select(SalonRecord).where(SalonRecord.id == place_id).with_for_update())
        if r is None or r.status != "approved":
            raise _error(404, "salon_not_found", "This place is not listed.")
        item = self._rentable(r, data.item_id)
        quote = self.quote(r, item, data.start, data.end, data.units)
        now = now_ist()
        if data.start == now.date() and _minute(data.time) <= now.hour * 60 + now.minute:
            raise _error(409, "bad_time", "Choose a time later today, or another day.")
        if quote.free < data.units:
            raise _error(409, "not_free", "Not enough are free for all of those days. Try other dates.")
        self._check_upcoming(user_id)
        what = item.name if data.units == 1 else f"{data.units} × {item.name}"
        b = SalonBookingRecord(
            id=str(uuid4()), salon_id=r.id, customer_id=user_id, item_id=item.id, units=data.units, service_name=what[:80],
            price=quote.price, minutes=0, day=data.start, end_day=quote.end, start_minute=_minute(data.time),
            customer_name=data.name.strip(), phone=data.phone, note=data.note.strip(),
            status="confirmed" if r.auto_confirm else "requested")
        return self._made(b, r, "new_booking")

    def _check_upcoming(self, user_id: str) -> None:
        upcoming = self.session.scalar(select(func.count()).select_from(SalonBookingRecord).where(
            SalonBookingRecord.customer_id == user_id, SalonBookingRecord.status.in_(OPEN),
            SalonBookingRecord.day >= now_ist().date()))
        if upcoming >= MAX_UPCOMING:
            raise _error(409, "too_many_bookings", f"You already have {MAX_UPCOMING} upcoming bookings or orders. Cancel one first.")

    def order(self, shop_id: str, user_id: str, data: OrderCreate) -> SalonBooking:
        """An order to collect and pay for at the shop. Prices are the shop's, never the customer's."""
        # The lock stops two people ordering the last portion.
        r = self.session.scalar(select(SalonRecord).where(SalonRecord.id == shop_id).with_for_update())
        if r is None or r.status != "approved":
            raise _error(404, "salon_not_found", "This shop is not listed.")
        if r.owner_id is None or not r.taking_bookings or r.kind not in (*SHOP_KINDS, HOME) or r.kind in VISIT_ONLY:
            raise _error(409, "not_orderable", "This shop does not take orders in the app right now.")
        now, hours = now_ist(), r.hours[data.day.weekday()] if r.hours else None
        when = datetime.combine(data.day, datetime.min.time()) + timedelta(minutes=_minute(data.time))
        if hours is None or not hours[0] <= data.time < hours[1]:
            raise _error(409, "shop_closed", "The shop is closed at that time. Choose another.")
        if when < now + timedelta(minutes=HOME_NOTICE_MINUTES if r.kind == HOME else PICKUP_NOTICE_MINUTES) or data.day > now.date() + timedelta(days=PICKUP_DAYS):
            raise _error(409, "bad_time", "Choose a later time, within a week.")
        self._check_upcoming(user_id)
        sold = {s.id: s for s in self.session.scalars(select(SalonServiceRecord).where(SalonServiceRecord.salon_id == shop_id))}
        wanted: dict[str, int] = defaultdict(int)
        for line in data.items:
            if line.id not in sold:
                raise _error(409, "items_changed", "The shop changed its price list. Open the shop again.")
            wanted[line.id] += line.quantity
            if wanted[line.id] > (MAX_COPIES if r.kind == "print" else MAX_QUANTITY):
                raise _error(422, "too_many", "That is too many for one order. Call the shop instead.")
        for i, n in wanted.items():
            if sold[i].for_day is not None and sold[i].for_day != data.day:
                raise _error(409, "other_day", f"{sold[i].name} is for another day. Order each day separately.")
            if sold[i].stock is not None:
                if sold[i].stock < n:
                    raise _error(409, "sold_out", f"Only {sold[i].stock} left of {sold[i].name}.")
                sold[i].stock -= n
        items = [{"id": i, "name": sold[i].name, "price": sold[i].price, "quantity": n} for i, n in wanted.items()]
        summary = ", ".join(f"{i['name']} ×{i['quantity']}" for i in items)
        b = SalonBookingRecord(
            id=str(uuid4()), salon_id=shop_id, customer_id=user_id, items=items, minutes=0,
            service_name=summary if len(summary) <= 80 else summary[:79] + "…",
            price=sum(i["price"] * i["quantity"] for i in items), day=data.day, start_minute=_minute(data.time),
            customer_name=data.name.strip(), phone=data.phone, note=data.note.strip(),
            status="confirmed" if r.auto_confirm else "requested")
        return self._made(b, r, "new_order")

    @staticmethod
    def _booking(b: SalonBookingRecord, r: SalonRecord) -> SalonBooking:
        # A home cook's door and number are shared only once they accept.
        hide = r.kind == HOME and b.status not in ("confirmed", "ready", "completed")
        today = now_ist().date()
        past = b.day < today if b.items else b.end_day < today if b.end_day else _ended(b, now_ist())
        return SalonBooking(
            id=b.id, kind=r.kind, items=b.items or [], salon_id=r.id, salon_name=r.name,
            salon_phone="" if hide else r.phone, address=r.area if hide else r.address,
            latitude=None if hide else r.latitude, longitude=None if hide else r.longitude,
            service_name=b.service_name, price=b.price, minutes=b.minutes, units=b.units, day=b.day, end_day=b.end_day,
            time=_clock(b.start_minute), customer_name=b.customer_name, customer_phone=b.phone, note=b.note,
            status=b.status, reason=b.reason, past=past)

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
        # One change at a time, so portions are never counted twice.
        self.session.scalar(select(SalonRecord.id).where(SalonRecord.id == r.id).with_for_update())
        self.session.refresh(b)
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
        if data.status in ("declined", "cancelled"):
            for line in b.items or []:
                item = self.session.get(SalonServiceRecord, line.get("id", ""))
                if item is not None and item.stock is not None:
                    item.stock += line["quantity"]
        self.session.commit()
        changed = self._booking(b, r)
        about = dict(what=b.service_name, when=_when(b.day, b.start_minute, b.end_day), place=r.name, reason=b.reason)
        if customer and not owner:
            notify(self.session, [r.owner_id], "cancelled_by_customer", **about)
        elif owner and not customer and data.status in ("confirmed", "ready", "declined", "cancelled"):
            notify(self.session, [b.customer_id], "cancelled_by_place" if data.status == "cancelled" else data.status, **about)
        return changed

    # -- reviews -----------------------------------------------------------------
    def review(self, salon_id: str, user_id: str, data: ReviewCreate) -> SalonDetail:
        r = self.record(salon_id)
        if r.owner_id == user_id:
            raise _error(403, "own_salon", "You cannot review your own salon.")
        self.session.merge(SalonReviewRecord(salon_id=salon_id, author_id=user_id, rating=data.rating, role=data.role if r.kind in EDUCATION_KINDS else "",
                                             body=data.body.strip(), created_at=datetime.now(UTC)))
        self.session.commit()
        return self.detail(salon_id, user_id)


@router.get("/salons", response_model=list[SalonSummary])
def list_salons(session: Db) -> list[SalonSummary]:
    return SalonRepository(session).approved()


@router.get("/shops", response_model=list[SalonSummary])
def list_shops(session: Db, kind: Literal["stay", "vehicle", "homefood", "education", "school", "college"] | None = None) -> list[SalonSummary]:
    return SalonRepository(session).approved(SHOP_KINDS if kind is None else EDUCATION_KINDS if kind == "education" else (kind,))


@router.get("/prices", response_model=list[Price])
def compare_prices(q: Annotated[str, Query(min_length=2, max_length=40)], session: Db, group: Literal["food", "grocery"] = "food") -> list[Price]:
    return SalonRepository(session).prices(q, group)


@router.get("/homefood", response_model=list[Dish])
def list_dishes(session: Db) -> list[Dish]:
    return SalonRepository(session).dishes()


@router.get("/salons/{place_id}/quote", response_model=Quote)
def rent_quote(place_id: str, item_id: str, start: date, end: date, session: Db, units: Annotated[int, Query(ge=1, le=20)] = 1) -> Quote:
    repo = SalonRepository(session)
    r = repo.record(place_id)
    return repo.quote(r, repo._rentable(r, item_id), start, end, units)


@router.post("/salons/{place_id}/rentals", response_model=SalonBooking, status_code=status.HTTP_201_CREATED, dependencies=[Depends(salon_booking_limiter)])
def rent_place(place_id: str, payload: RentCreate, user: User, session: Db) -> SalonBooking:
    return SalonRepository(session).rent(place_id, user["id"], payload)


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
