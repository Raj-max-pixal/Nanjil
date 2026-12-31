"""Private messages and the friends map.

Only friends, two accounts that follow each other, can message or see each
other, so a stranger can do neither and unfollowing ends both at once. Showing
yourself on the map is off until you turn it on, and a place older than an hour
is not shown.
"""

from datetime import UTC, datetime, timedelta
from typing import Annotated

from fastapi import APIRouter, Depends, status
from pydantic import BaseModel, Field, model_validator
from sqlalchemy import and_, func, or_, select, update
from sqlalchemy.orm import Session

from .alerts import message_alert
from .blocks import blocked_between
from .db import get_session
from .models import ChatMessageRecord, FollowRecord, PresenceRecord, ServiceBookingRecord, ServiceProviderRecord, UserRecord
from .problems import _error
from .ratelimit import RateLimiter
from .repositories import CommunityRepository
from .schemas import Author
from .security import get_current_user

router = APIRouter(prefix="/api/v1")
Me = Annotated[dict, Depends(get_current_user)]
Db = Annotated[Session, Depends(get_session)]

FRESH = timedelta(hours=1)
send_limiter = RateLimiter("chat", limit=40, window_seconds=60)
find_limiter = RateLimiter("find_person", limit=30, window_seconds=60)


class Spot(BaseModel):
    lat: float = Field(ge=-90, le=90)
    lng: float = Field(ge=-180, le=180)


class Sharing(Spot):
    going_to: str = Field(default="", max_length=60)


class NewMessage(BaseModel):
    body: str = Field(default="", max_length=500)
    lat: float | None = Field(default=None, ge=-90, le=90)
    lng: float | None = Field(default=None, ge=-180, le=180)

    @model_validator(mode="after")
    def something_to_send(self) -> "NewMessage":
        self.body = self.body.strip()
        if (self.lat is None) != (self.lng is None):
            raise ValueError("A place needs both numbers.")
        if not self.body and self.lat is None:
            raise ValueError("Write a message first.")
        return self


class Message(BaseModel):
    id: int
    mine: bool
    body: str
    lat: float | None
    lng: float | None
    sent_at: datetime


class Friend(BaseModel):
    user: Author
    unread: int
    last: str | None
    lat: float | None
    lng: float | None
    seen_at: datetime | None
    going_to: str = ""


class Friends(BaseModel):
    sharing: bool
    friends: list[Friend]


def _aware(when: datetime) -> datetime:
    return when if when.tzinfo else when.replace(tzinfo=UTC)


def _friend_ids(session: Session, me: str) -> list[str]:
    back = select(FollowRecord.follower_id).where(FollowRecord.followed_id == me)
    return list(session.scalars(select(FollowRecord.followed_id).where(FollowRecord.follower_id == me, FollowRecord.followed_id.in_(back))))


def _friend(session: Session, me: str, other: str) -> None:
    person = session.get(UserRecord, other)
    if blocked_between(session, me, other):
        raise _error(status.HTTP_403_FORBIDDEN, "blocked", "You can't message this person.")
    friends = session.get(FollowRecord, (me, other)) and session.get(FollowRecord, (other, me))
    if person is None or not person.is_active or not (friends or _working_together(session, me, other)):
        raise _error(status.HTTP_403_FORBIDDEN, "not_friends", "You can message someone once you both follow each other.")


def _working_together(session: Session, a: str, b: str) -> bool:
    """A worker and a customer can talk while an accepted job is open."""
    one_way = lambda customer, worker: and_(ServiceBookingRecord.customer_id == customer, ServiceProviderRecord.provider_user_id == worker)
    return session.scalar(select(ServiceBookingRecord.id).join(ServiceProviderRecord, ServiceProviderRecord.id == ServiceBookingRecord.provider_id)
                          .where(or_(one_way(a, b), one_way(b, a)), ServiceBookingRecord.status.in_(["confirmed", "in_progress"])).limit(1)) is not None


def _between(a: str, b: str):
    return or_(and_(ChatMessageRecord.sender_id == a, ChatMessageRecord.recipient_id == b),
               and_(ChatMessageRecord.sender_id == b, ChatMessageRecord.recipient_id == a))


def _message(record: ChatMessageRecord, me: str) -> Message:
    return Message(id=record.id, mine=record.sender_id == me, body=record.body, lat=record.lat, lng=record.lng, sent_at=_aware(record.created_at))


@router.get("/people/{username}", response_model=Author)
def find_person(username: str, user: Me, session: Db) -> Author:
    find_limiter.check(user["id"])
    record = session.scalar(select(UserRecord).where(func.lower(UserRecord.username) == username.strip().lstrip("@").lower(), UserRecord.is_active.is_(True)))
    if record is None:
        raise _error(status.HTTP_404_NOT_FOUND, "user_not_found", "Nobody has that username.")
    return CommunityRepository.author_schema(record)


@router.get("/friends", response_model=Friends)
def friends(user: Me, session: Db) -> Friends:
    me = user["id"]
    ids = _friend_ids(session, me)
    people = session.scalars(select(UserRecord).where(UserRecord.id.in_(ids), UserRecord.is_active.is_(True)).order_by(func.lower(UserRecord.full_name))).all()
    since = datetime.now(UTC) - FRESH
    out = []
    for person in people:
        last = session.scalar(select(ChatMessageRecord).where(_between(me, person.id)).order_by(ChatMessageRecord.id.desc()).limit(1))
        unread = session.scalar(select(func.count()).select_from(ChatMessageRecord).where(
            ChatMessageRecord.sender_id == person.id, ChatMessageRecord.recipient_id == me, ChatMessageRecord.read_at.is_(None))) or 0
        at = session.get(PresenceRecord, person.id)
        if at is not None and _aware(at.updated_at) < since:
            at = None
        out.append(Friend(user=CommunityRepository.author_schema(person), unread=unread, last=None if last is None else (last.body or "Shared a location"),
                          lat=at.lat if at else None, lng=at.lng if at else None, seen_at=_aware(at.updated_at) if at else None,
                          going_to=at.going_to if at else ""))
    mine = session.get(PresenceRecord, me)
    return Friends(sharing=mine is not None and _aware(mine.updated_at) >= since, friends=out)


@router.get("/chat/{user_id}", response_model=list[Message])
def conversation(user_id: str, user: Me, session: Db) -> list[Message]:
    me = user["id"]
    _friend(session, me, user_id)
    rows = session.scalars(select(ChatMessageRecord).where(_between(me, user_id)).order_by(ChatMessageRecord.id.desc()).limit(100)).all()
    out = [_message(r, me) for r in reversed(rows)]
    session.execute(update(ChatMessageRecord).where(ChatMessageRecord.sender_id == user_id, ChatMessageRecord.recipient_id == me,
                                                    ChatMessageRecord.read_at.is_(None)).values(read_at=datetime.now(UTC)))
    session.commit()
    return out


@router.post("/chat/{user_id}", response_model=Message, status_code=status.HTTP_201_CREATED)
def send(user_id: str, payload: NewMessage, user: Me, session: Db) -> Message:
    send_limiter.check(user["id"])
    _friend(session, user["id"], user_id)
    record = ChatMessageRecord(sender_id=user["id"], recipient_id=user_id, body=payload.body, lat=payload.lat, lng=payload.lng)
    session.add(record)
    session.commit()
    session.refresh(record)
    answer = _message(record, user["id"])
    message_alert(session, user, user_id)
    return answer


@router.put("/me/presence", status_code=status.HTTP_204_NO_CONTENT)
def show_me(spot: Sharing, user: Me, session: Db) -> None:
    record = session.get(PresenceRecord, user["id"])
    if record is None:
        record = PresenceRecord(user_id=user["id"])
        session.add(record)
    # About ten metres is near enough to meet.
    record.lat, record.lng, record.updated_at = round(spot.lat, 4), round(spot.lng, 4), datetime.now(UTC)
    record.going_to = spot.going_to.strip()
    session.commit()


@router.delete("/me/presence", status_code=status.HTTP_204_NO_CONTENT)
def hide_me(user: Me, session: Db) -> None:
    record = session.get(PresenceRecord, user["id"])
    if record is not None:
        session.delete(record)
        session.commit()
