"""Workers who list themselves. A listing is shown only after an administrator
has checked it, and it carries no phone number or address: customers book in
the app."""

from typing import Annotated, Literal
from uuid import uuid4

from fastapi import APIRouter, Depends, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from .alerts import notify
from .db import get_session
from .models import ServiceBookingRecord, ServiceProviderRecord, UserRecord
from .problems import _error, no_phone_number
from .security import get_current_user, require_permission
from .trust import add_audit

router = APIRouter(prefix="/api/v1")
Me = Annotated[dict, Depends(get_current_user)]
Db = Annotated[Session, Depends(get_session)]

Kind = Literal["Electrician", "Plumber", "Cleaning", "AC repair", "Mechanic", "Carpenter", "Painter"]


class Listing(BaseModel):
    category: Kind
    locality: str = Field(min_length=2, max_length=100)
    about: str = Field(min_length=10, max_length=400)
    starting_price: int | None = Field(default=None, ge=0, le=100_000)
    taking_work: bool = True


class MyListing(Listing):
    checked: bool


class Waiting(BaseModel):
    id: str
    name: str
    username: str
    category: str
    locality: str
    about: str
    starting_price: int | None


class Decision(BaseModel):
    approve: bool


def _mine(session: Session, user_id: str) -> ServiceProviderRecord | None:
    return session.scalar(select(ServiceProviderRecord).where(ServiceProviderRecord.provider_user_id == user_id))


def _show(record: ServiceProviderRecord) -> MyListing:
    return MyListing(category=record.category, locality=record.locality, about=record.description,
                     starting_price=record.starting_price, taking_work=record.is_available, checked=record.is_verified)


@router.get("/me/worker", response_model=MyListing | None)
def my_listing(user: Me, session: Db) -> MyListing | None:
    record = _mine(session, user["id"])
    return None if record is None else _show(record)


@router.put("/me/worker", response_model=MyListing)
def save_listing(payload: Listing, user: Me, session: Db) -> MyListing:
    no_phone_number(payload.about)
    no_phone_number(payload.locality)
    person = session.get(UserRecord, user["id"])
    record = _mine(session, user["id"])
    if record is None:
        record = ServiceProviderRecord(id=str(uuid4()), provider_user_id=user["id"], rating=0, jobs_completed=0, is_verified=False)
        session.add(record)
    # What was checked has changed, so it is checked again.
    elif (record.category, record.locality, record.description) != (payload.category, payload.locality.strip(), payload.about.strip()):
        record.is_verified = False
    record.name = person.full_name
    record.category, record.locality, record.description = payload.category, payload.locality.strip(), payload.about.strip()
    record.service_area = f"{record.locality} and nearby"
    record.starting_price, record.is_available = payload.starting_price, payload.taking_work
    record.availability = "Taking work" if payload.taking_work else "Not taking work"
    session.commit()
    return _show(record)


def _remove(session: Session, record: ServiceProviderRecord) -> None:
    """Gone entirely, unless someone's booking history still points at it."""
    if session.scalar(select(ServiceBookingRecord.id).where(ServiceBookingRecord.provider_id == record.id).limit(1)):
        record.provider_user_id, record.name, record.description = None, "Former provider", ""
        record.is_available = record.is_verified = False
    else:
        session.delete(record)


@router.delete("/me/worker", status_code=status.HTTP_204_NO_CONTENT)
def leave(user: Me, session: Db) -> None:
    record = _mine(session, user["id"])
    if record is not None:
        _remove(session, record)
        session.commit()


Checker = Annotated[dict, Depends(require_permission("moderation:manage"))]


@router.get("/admin/workers/pending", response_model=list[Waiting])
def waiting(_: Checker, session: Db) -> list[Waiting]:
    rows = session.execute(select(ServiceProviderRecord, UserRecord).join(UserRecord, UserRecord.id == ServiceProviderRecord.provider_user_id)
                           .where(ServiceProviderRecord.is_verified.is_(False)).order_by(ServiceProviderRecord.created_at).limit(100)).all()
    return [Waiting(id=r.id, name=r.name, username=u.username, category=r.category, locality=r.locality, about=r.description,
                    starting_price=r.starting_price) for r, u in rows]


@router.post("/admin/workers/{listing_id}/decision", status_code=status.HTTP_204_NO_CONTENT)
def decide(listing_id: str, payload: Decision, user: Checker, session: Db) -> None:
    record = session.get(ServiceProviderRecord, listing_id)
    if record is None or record.provider_user_id is None:
        raise _error(status.HTTP_404_NOT_FOUND, "listing_not_found", "That listing was not found.")
    owner = record.provider_user_id
    if payload.approve:
        record.is_verified = True
    else:
        _remove(session, record)
    add_audit(session, user["id"], "worker.approve" if payload.approve else "worker.reject", "worker", listing_id)
    session.commit()
    notify(session, [owner], "worker_approved" if payload.approve else "worker_rejected")
