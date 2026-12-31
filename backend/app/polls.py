"""Community polls. An admin writes the question; each signed-in person has one vote."""

from datetime import date, datetime
from typing import Annotated
from uuid import uuid4

from fastapi import APIRouter, Depends, status
from pydantic import BaseModel, Field, field_validator
from sqlalchemy import delete, func, select
from sqlalchemy.orm import Session

from . import salons
from .db import get_session
from .models import PollRecord, PollVoteRecord
from .problems import _error
from .security import get_current_user, get_optional_user, require_permission
from .trust import add_audit

router = APIRouter(prefix="/api/v1")
Me = Annotated[dict, Depends(get_current_user)]
Viewer = Annotated[dict | None, Depends(get_optional_user)]
Admin = Annotated[dict, Depends(require_permission("moderation:manage"))]
Db = Annotated[Session, Depends(get_session)]


class Poll(BaseModel):
    id: str
    question: str
    options: list[str]
    votes: list[int]
    closes_on: date
    open: bool
    my_choice: int | None


class NewPoll(BaseModel):
    question: str = Field(min_length=8, max_length=200)
    options: list[str] = Field(min_length=2, max_length=5)
    closes_on: date

    @field_validator("options")
    @classmethod
    def _clean(cls, value: list[str]) -> list[str]:
        value = [v.strip() for v in value if v.strip()]
        if len(value) < 2 or len(set(value)) != len(value) or any(len(v) > 80 for v in value):
            raise ValueError("Give two to five different answers of up to 80 letters.")
        return value


class Vote(BaseModel):
    choice: int = Field(ge=0, le=4)


def _today() -> date:
    return salons.now_ist().date()


def _show(session: Session, poll: PollRecord, me: str | None) -> Poll:
    counts = dict(session.execute(select(PollVoteRecord.choice, func.count()).where(PollVoteRecord.poll_id == poll.id).group_by(PollVoteRecord.choice)).all())
    mine = session.get(PollVoteRecord, (poll.id, me)) if me else None
    return Poll(id=poll.id, question=poll.question, options=poll.options, votes=[counts.get(i, 0) for i in range(len(poll.options))],
                closes_on=poll.closes_on, open=poll.closes_on >= _today(), my_choice=None if mine is None else mine.choice)


@router.get("/polls", response_model=list[Poll])
def polls(viewer: Viewer, session: Db) -> list[Poll]:
    rows = session.scalars(select(PollRecord).order_by(PollRecord.created_at.desc()).limit(20)).all()
    return [_show(session, poll, viewer["id"] if viewer else None) for poll in rows]


@router.post("/polls/{poll_id}/vote", response_model=Poll)
def vote(poll_id: str, payload: Vote, user: Me, session: Db) -> Poll:
    poll = session.get(PollRecord, poll_id)
    if poll is None:
        raise _error(status.HTTP_404_NOT_FOUND, "poll_not_found", "That poll was not found.")
    if poll.closes_on < _today():
        raise _error(status.HTTP_409_CONFLICT, "poll_closed", "This poll has closed.")
    if payload.choice >= len(poll.options):
        raise _error(422, "no_such_answer", "Choose one of the answers shown.")
    if session.get(PollVoteRecord, (poll_id, user["id"])) is not None:
        raise _error(status.HTTP_409_CONFLICT, "already_voted", "You have already voted.")
    session.add(PollVoteRecord(poll_id=poll_id, user_id=user["id"], choice=payload.choice))
    session.commit()
    return _show(session, poll, user["id"])


@router.post("/admin/polls", response_model=Poll, status_code=status.HTTP_201_CREATED)
def create(payload: NewPoll, actor: Admin, session: Db) -> Poll:
    if payload.closes_on < _today():
        raise _error(422, "date_past", "Choose today or a later day.")
    poll = PollRecord(id=str(uuid4()), question=payload.question.strip(), options=payload.options, closes_on=payload.closes_on)
    session.add(poll)
    add_audit(session, actor["id"], "poll.created", "poll", poll.id, {})
    session.commit()
    return _show(session, poll, None)


@router.delete("/admin/polls/{poll_id}", status_code=status.HTTP_204_NO_CONTENT)
def remove(poll_id: str, actor: Admin, session: Db) -> None:
    session.execute(delete(PollVoteRecord).where(PollVoteRecord.poll_id == poll_id))
    session.execute(delete(PollRecord).where(PollRecord.id == poll_id))
    add_audit(session, actor["id"], "poll.removed", "poll", poll_id, {})
    session.commit()
