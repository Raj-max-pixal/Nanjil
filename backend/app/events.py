"""Festivals, holidays and public events, soonest first.

Built-in dates come from ``events_catalog``. Anyone signed in can add an event;
a moderator checks it before it is public.
"""

import re
from datetime import date, timedelta
from typing import Annotated, Literal
from uuid import uuid4

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field, field_validator, model_validator
from sqlalchemy import delete, func, select
from sqlalchemy.orm import Session

from . import salons
from .alerts import moderators, notify
from .db import get_session
from .events_catalog import EVENTS
from .models import CityEventRecord, EventGoingRecord, SpotPhotoRecord
from .ratelimit import event_limiter
from .security import PERMISSIONS, get_current_user, get_optional_user, require_permission
from .trust import add_audit

router = APIRouter(prefix="/api/v1")
Me = Annotated[dict, Depends(get_current_user)]
Viewer = Annotated[dict | None, Depends(get_optional_user)]
Moderator = Annotated[dict, Depends(require_permission("moderation:manage"))]
Db = Annotated[Session, Depends(get_session)]
MAX_WAITING = 5


class CityEvent(BaseModel):
    id: str
    title: str
    title_ta: str
    kind: str
    basis: str
    link: str
    place: str
    town: str
    summary: str
    summary_ta: str
    day: date
    end_day: date
    time: str
    holiday: str
    price: str
    phone: str
    photo_url: str | None
    status: str
    review_note: str | None
    cancelled: bool
    mine: bool
    going: int
    i_go: bool


class NewEvent(BaseModel):
    title: str = Field(min_length=4, max_length=140)
    kind: Literal["temple", "church", "mosque", "culture", "sports", "market", "learning", "health", "other"]
    place: str = Field(min_length=3, max_length=160)
    town: str = Field(min_length=2, max_length=80)
    summary: str = Field(min_length=10, max_length=1200)
    day: date
    end_day: date
    time: str = Field(default="", pattern=r"^(([01]\d|2[0-3]):[0-5]\d)?$")
    price: str = Field(default="", max_length=60)
    phone: str = Field(default="", max_length=20)
    link: str = Field(default="", max_length=300)

    @field_validator("title", "place", "town", "summary", "price", "link")
    @classmethod
    def _trim(cls, value: str) -> str:
        return value.strip()

    @field_validator("phone")
    @classmethod
    def _phone(cls, value: str) -> str:
        return salons.clean_phone(value) if value.strip() else ""

    @field_validator("link")
    @classmethod
    def _web(cls, value: str) -> str:
        if value and not re.match(r"^https?://[^\s/]+\.[^\s]+$", value):
            raise ValueError("The link must start with https://")
        return value

    @model_validator(mode="after")
    def _dates(self) -> "NewEvent":
        today = salons.now_ist().date()
        if not today <= self.day <= self.end_day <= today + timedelta(days=400) or (self.end_day - self.day).days > 60:
            raise ValueError("Choose dates from today, up to a year ahead.")
        return self


class Verdict(BaseModel):
    approve: bool
    review_note: str | None = Field(default=None, max_length=300)


def _error(code: int, name: str, message: str) -> HTTPException:
    return HTTPException(status_code=code, detail={"code": name, "message": message})


def seed_events(session: Session) -> None:
    for item in EVENTS:
        record = session.get(CityEventRecord, item["id"])
        if record is None:
            session.add(CityEventRecord(**item))
        else:
            for key, value in item.items():
                setattr(record, key, value)
    session.commit()


def _show(session: Session, rows: list[CityEventRecord], user: dict | None) -> list[CityEvent]:
    ids, me = [r.id for r in rows], user["id"] if user else None
    counts = dict(session.execute(select(EventGoingRecord.event_id, func.count()).where(EventGoingRecord.event_id.in_(ids))
                                  .group_by(EventGoingRecord.event_id)).all())
    mine = set(session.scalars(select(EventGoingRecord.event_id).where(
        EventGoingRecord.event_id.in_(ids), EventGoingRecord.user_id == me))) if me else set()
    plain = [f for f in CityEvent.model_fields if f not in ("mine", "going", "i_go")]
    return [CityEvent(**{f: getattr(r, f) for f in plain}, mine=me is not None and r.submitted_by == me,
                      going=counts.get(r.id, 0), i_go=r.id in mine) for r in rows]


def _get(session: Session, event_id: str, user: dict | None) -> CityEventRecord:
    r = session.get(CityEventRecord, event_id)
    allowed = r is not None and (r.status == "approved" or (user is not None and (
        r.submitted_by == user["id"] or any("moderation:manage" in PERMISSIONS.get(x, set()) for x in user["roles"]))))
    if not allowed:
        raise _error(404, "event_not_found", "This event is not listed any more.")
    return r


def _mine(session: Session, event_id: str, user: dict) -> CityEventRecord:
    r = _get(session, event_id, user)
    if r.submitted_by != user["id"]:
        raise _error(403, "not_yours", "Only the person who added this event can change it.")
    return r


@router.get("/city-events", response_model=list[CityEvent])
def list_events(viewer: Viewer, session: Db) -> list[CityEvent]:
    rows = session.scalars(select(CityEventRecord).where(
        CityEventRecord.status == "approved", CityEventRecord.end_day >= salons.now_ist().date())
        .order_by(CityEventRecord.day, CityEventRecord.time, CityEventRecord.title).limit(300)).all()
    return _show(session, list(rows), viewer)


@router.get("/city-events/mine", response_model=list[CityEvent])
def my_events(user: Me, session: Db) -> list[CityEvent]:
    rows = session.scalars(select(CityEventRecord).where(CityEventRecord.submitted_by == user["id"])
                           .order_by(CityEventRecord.day.desc()).limit(100)).all()
    return _show(session, list(rows), user)


@router.get("/city-events/{event_id}", response_model=CityEvent)
def one_event(event_id: str, viewer: Viewer, session: Db) -> CityEvent:
    return _show(session, [_get(session, event_id, viewer)], viewer)[0]


@router.post("/city-events", response_model=CityEvent, status_code=status.HTTP_201_CREATED, dependencies=[Depends(event_limiter)])
def add_event(payload: NewEvent, user: Me, session: Db) -> CityEvent:
    waiting = session.scalar(select(func.count()).select_from(CityEventRecord).where(
        CityEventRecord.submitted_by == user["id"], CityEventRecord.status == "pending"))
    if waiting >= MAX_WAITING:
        raise _error(409, "too_many_waiting", f"You already have {MAX_WAITING} events waiting for a check.")
    r = CityEventRecord(id=str(uuid4()), basis="organiser", status="pending", submitted_by=user["id"], **payload.model_dump())
    session.add(r)
    session.commit()
    notify(session, moderators(session), "event_waiting", what=r.title)
    return _show(session, [r], user)[0]


@router.post("/city-events/{event_id}/cancel", response_model=CityEvent)
def cancel_event(event_id: str, user: Me, session: Db) -> CityEvent:
    r = _mine(session, event_id, user)
    if not r.cancelled:
        r.cancelled = True
        session.commit()
        goers = list(session.scalars(select(EventGoingRecord.user_id).where(EventGoingRecord.event_id == r.id)))
        notify(session, goers, "event_cancelled", id=r.id, what=r.title)
    return _show(session, [r], user)[0]


@router.delete("/city-events/{event_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_event(event_id: str, user: Me, session: Db) -> None:
    r = _mine(session, event_id, user)
    session.execute(delete(SpotPhotoRecord).where(SpotPhotoRecord.spot_id == f"event:{r.id}"))
    session.execute(delete(EventGoingRecord).where(EventGoingRecord.event_id == r.id))
    session.delete(r)
    session.commit()


def _going(event_id: str, user: dict, session: Session, on: bool) -> CityEvent:
    r = _get(session, event_id, user)
    if on and (r.status != "approved" or r.cancelled or r.end_day < salons.now_ist().date()):
        raise _error(409, "event_over", "This event is over, cancelled or not public yet.")
    if on:
        session.merge(EventGoingRecord(event_id=r.id, user_id=user["id"]))
    else:
        session.execute(delete(EventGoingRecord).where(EventGoingRecord.event_id == r.id, EventGoingRecord.user_id == user["id"]))
    session.commit()
    return _show(session, [r], user)[0]


@router.post("/city-events/{event_id}/going", response_model=CityEvent)
def go(event_id: str, user: Me, session: Db) -> CityEvent:
    return _going(event_id, user, session, True)


@router.delete("/city-events/{event_id}/going", response_model=CityEvent)
def not_going(event_id: str, user: Me, session: Db) -> CityEvent:
    return _going(event_id, user, session, False)


@router.get("/admin/city-events/pending", response_model=list[CityEvent])
def pending_events(user: Moderator, session: Db) -> list[CityEvent]:
    rows = session.scalars(select(CityEventRecord).where(CityEventRecord.status == "pending").order_by(CityEventRecord.day)).all()
    return _show(session, list(rows), user)


@router.post("/admin/city-events/{event_id}/decision", status_code=status.HTTP_204_NO_CONTENT)
def decide_event(event_id: str, payload: Verdict, user: Moderator, session: Db) -> None:
    r = _get(session, event_id, user)
    if r.submitted_by is None or r.status == "rejected" or (payload.approve and r.status == "approved"):
        raise _error(409, "already_decided", "This event has already been checked.")
    if not payload.approve and not (payload.review_note or "").strip():
        raise _error(422, "reason_required", "Say why, so the person can fix it.")
    r.status, r.review_note = "approved" if payload.approve else "rejected", payload.review_note
    add_audit(session, user["id"], f"event.{r.status}", "event", r.id, {"title": r.title})
    session.commit()
    notify(session, [r.submitted_by], f"event_{r.status}", id=r.id, what=r.title, reason=r.review_note or "")
