"""Jobs and rentals that people post themselves. A moderator checks each one before it is public."""

from datetime import datetime
from typing import Annotated, Literal
from uuid import uuid4

from fastapi import APIRouter, Depends, status
from pydantic import BaseModel, Field, field_validator
from sqlalchemy import delete, func, select
from sqlalchemy.orm import Session

from .alerts import moderators, notify
from .blocks import blocked_between
from .db import get_session
from .models import JobApplicationRecord, JobRecord, RentalRecord, UserRecord
from .problems import _error
from .ratelimit import listing_limiter
from .security import get_current_user, require_permission
from .trust import add_audit

router = APIRouter(prefix="/api/v1")
Me = Annotated[dict, Depends(get_current_user)]
Moderator = Annotated[dict, Depends(require_permission("moderation:manage"))]
Db = Annotated[Session, Depends(get_session)]
MAX_WAITING = 3
RECORDS = {"job": JobRecord, "rental": RentalRecord}


class _New(BaseModel):
    title: str = Field(min_length=4, max_length=140)
    locality: str = Field(min_length=2, max_length=100)
    phone: str = Field(min_length=10, max_length=20, pattern=r"^\+?[0-9 ]+$")

    @field_validator("*", mode="before")
    @classmethod
    def _trim(cls, value):
        return value.strip() if isinstance(value, str) else value


class NewJob(_New):
    company: str = Field(min_length=2, max_length=140)
    category: Literal["Jobs", "Part-time", "Services"]
    pay: str = Field(min_length=2, max_length=80)
    description: str = Field(min_length=10, max_length=1200)


class NewRental(_New):
    rental_type: Literal["Homes", "PG", "Shops"]
    price: str = Field(min_length=2, max_length=80)
    details: str = Field(min_length=10, max_length=1200)


class MyListing(BaseModel):
    id: str
    kind: str
    title: str
    locality: str
    status: str


class Waiting(BaseModel):
    id: str
    kind: str
    title: str
    lines: list[str]


def _room(session: Session, me: str) -> None:
    waiting = sum(session.scalar(select(func.count()).select_from(r).where(r.posted_by == me, r.status == "pending")) for r in RECORDS.values())
    if waiting >= MAX_WAITING:
        raise _error(status.HTTP_409_CONFLICT, "too_many_waiting", "Wait until your earlier posts are checked.")


def _save(session: Session, record, kind: str) -> MyListing:
    session.add(record)
    session.commit()
    notify(session, moderators(session), "listing_waiting", title=record.title)
    return MyListing(id=record.id, kind=kind, title=record.title, locality=record.locality, status=record.status)


@router.post("/work", response_model=MyListing, status_code=status.HTTP_201_CREATED)
def post_job(payload: NewJob, user: Me, session: Db) -> MyListing:
    listing_limiter.check(user["id"])
    _room(session, user["id"])
    return _save(session, JobRecord(id=str(uuid4()), posted_by=user["id"], status="pending", is_verified=False, **payload.model_dump()), "job")


@router.post("/rentals", response_model=MyListing, status_code=status.HTTP_201_CREATED)
def post_rental(payload: NewRental, user: Me, session: Db) -> MyListing:
    listing_limiter.check(user["id"])
    _room(session, user["id"])
    owner = session.get(UserRecord, user["id"])
    return _save(session, RentalRecord(id=str(uuid4()), posted_by=user["id"], status="pending", is_verified=False,
                                       contact_name=owner.full_name, **payload.model_dump()), "rental")


@router.get("/listings/mine", response_model=list[MyListing])
def mine(user: Me, session: Db) -> list[MyListing]:
    out = []
    for kind, record in RECORDS.items():
        for item in session.scalars(select(record).where(record.posted_by == user["id"]).order_by(record.created_at.desc())):
            out.append(MyListing(id=item.id, kind=kind, title=item.title, locality=item.locality, status=item.status))
    return out


def _find(session: Session, kind: str, listing_id: str):
    record = RECORDS.get(kind)
    item = session.get(record, listing_id) if record else None
    if item is None:
        raise _error(status.HTTP_404_NOT_FOUND, "listing_not_found", "That post was not found.")
    return item


@router.delete("/listings/{kind}/{listing_id}", status_code=status.HTTP_204_NO_CONTENT)
def remove(kind: str, listing_id: str, user: Me, session: Db) -> None:
    item = _find(session, kind, listing_id)
    if item.posted_by != user["id"]:
        raise _error(status.HTTP_404_NOT_FOUND, "listing_not_found", "That post was not found.")
    if kind == "job":
        session.execute(delete(JobApplicationRecord).where(JobApplicationRecord.job_id == listing_id))
    session.delete(item)
    session.commit()


@router.get("/admin/listings/pending", response_model=list[Waiting])
def pending(_: Moderator, session: Db) -> list[Waiting]:
    out = []
    for kind, record in RECORDS.items():
        for item in session.scalars(select(record).where(record.status == "pending").order_by(record.created_at).limit(100)):
            facts = [item.company, item.pay, item.description] if kind == "job" else [item.rental_type, item.price, item.details]
            out.append(Waiting(id=item.id, kind=kind, title=item.title, lines=[*facts, item.locality, f"Phone {item.phone}. Call before approving."]))
    return out


class Decision(BaseModel):
    approve: bool
    reason: str = Field(default="", max_length=300)


@router.post("/admin/listings/{kind}/{listing_id}/decision", status_code=status.HTTP_204_NO_CONTENT)
def decide(kind: str, listing_id: str, payload: Decision, actor: Moderator, session: Db) -> None:
    item = _find(session, kind, listing_id)
    item.status = "approved" if payload.approve else "rejected"
    add_audit(session, actor["id"], f"listing.{item.status}", kind, listing_id, {"reason": payload.reason})
    session.commit()
    notify(session, [item.posted_by], "listing_approved" if payload.approve else "listing_rejected", title=item.title, reason=payload.reason)


class Apply(BaseModel):
    phone: str = Field(min_length=10, max_length=20, pattern=r"^\+?[0-9 ]+$")
    note: str = Field(default="", max_length=500)


class Application(BaseModel):
    job_id: str
    job_title: str
    user_id: str
    name: str
    phone: str
    note: str
    status: str


class Answer(BaseModel):
    status: Literal["selected", "declined"]


def _application(session: Session, record: JobApplicationRecord, job: JobRecord) -> Application:
    person = session.get(UserRecord, record.user_id)
    return Application(job_id=job.id, job_title=job.title, user_id=record.user_id, name=person.full_name,
                       phone=record.phone, note=record.note, status=record.status)


@router.post("/work/{job_id}/apply", response_model=Application, status_code=status.HTTP_201_CREATED)
def apply(job_id: str, payload: Apply, user: Me, session: Db) -> Application:
    listing_limiter.check(user["id"])
    job = session.get(JobRecord, job_id)
    if job is None or job.status != "approved" or not job.is_active or job.posted_by is None:
        raise _error(status.HTTP_404_NOT_FOUND, "listing_not_found", "That job is not open for applications.")
    if job.posted_by == user["id"]:
        raise _error(status.HTTP_409_CONFLICT, "own_job", "This is your own post.")
    if blocked_between(session, user["id"], job.posted_by):
        raise _error(status.HTTP_403_FORBIDDEN, "blocked", "You can't apply to this job.")
    if session.get(JobApplicationRecord, (job_id, user["id"])) is not None:
        raise _error(status.HTTP_409_CONFLICT, "already_applied", "You have already applied.")
    record = JobApplicationRecord(job_id=job_id, user_id=user["id"], phone=payload.phone.strip(), note=payload.note.strip())
    session.add(record)
    session.commit()
    notify(session, [job.posted_by], "application_new", title=job.title)
    return _application(session, record, job)


@router.get("/applications/mine", response_model=list[Application])
def my_applications(user: Me, session: Db) -> list[Application]:
    rows = session.execute(select(JobApplicationRecord, JobRecord).join(JobRecord, JobRecord.id == JobApplicationRecord.job_id)
                           .where(JobApplicationRecord.user_id == user["id"]).order_by(JobApplicationRecord.created_at.desc()))
    return [_application(session, record, job) for record, job in rows]


@router.get("/applications/received", response_model=list[Application])
def received(user: Me, session: Db) -> list[Application]:
    rows = session.execute(select(JobApplicationRecord, JobRecord).join(JobRecord, JobRecord.id == JobApplicationRecord.job_id)
                           .where(JobRecord.posted_by == user["id"]).order_by(JobApplicationRecord.created_at.desc()).limit(100))
    return [_application(session, record, job) for record, job in rows]


@router.post("/applications/{job_id}/{applicant_id}", response_model=Application)
def answer(job_id: str, applicant_id: str, payload: Answer, user: Me, session: Db) -> Application:
    job = session.get(JobRecord, job_id)
    record = session.get(JobApplicationRecord, (job_id, applicant_id))
    if job is None or record is None or job.posted_by != user["id"]:
        raise _error(status.HTTP_404_NOT_FOUND, "application_not_found", "That application was not found.")
    record.status = payload.status
    session.commit()
    notify(session, [applicant_id], "application_selected" if payload.status == "selected" else "application_declined", title=job.title)
    return _application(session, record, job)
