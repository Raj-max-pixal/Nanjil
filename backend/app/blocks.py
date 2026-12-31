"""Blocking a person: they can no longer follow or message you."""

from typing import Annotated

from fastapi import APIRouter, Depends, status
from sqlalchemy import and_, delete, func, or_, select
from sqlalchemy.orm import Session

from .db import get_session
from .models import BlockRecord, FollowRecord, UserRecord
from .problems import _error
from .repositories import CommunityRepository
from .schemas import Author
from .security import get_current_user

router = APIRouter(prefix="/api/v1")
Me = Annotated[dict, Depends(get_current_user)]
Db = Annotated[Session, Depends(get_session)]


def blocked_between(session: Session, a: str, b: str) -> bool:
    """True when either of the two has blocked the other."""
    return session.scalar(select(func.count()).select_from(BlockRecord).where(or_(
        and_(BlockRecord.blocker_id == a, BlockRecord.blocked_id == b),
        and_(BlockRecord.blocker_id == b, BlockRecord.blocked_id == a)))) > 0


@router.get("/blocks", response_model=list[Author])
def my_blocks(user: Me, session: Db) -> list[Author]:
    people = session.scalars(select(UserRecord).join(BlockRecord, BlockRecord.blocked_id == UserRecord.id)
                             .where(BlockRecord.blocker_id == user["id"]).order_by(BlockRecord.created_at.desc()))
    return [CommunityRepository.author_schema(person) for person in people]


@router.put("/users/{user_id}/block", status_code=status.HTTP_204_NO_CONTENT)
def block(user_id: str, user: Me, session: Db) -> None:
    me = user["id"]
    if user_id == me:
        raise _error(status.HTTP_409_CONFLICT, "cannot_block_self", "You cannot block your own account.")
    if session.get(UserRecord, user_id) is None:
        raise _error(status.HTTP_404_NOT_FOUND, "user_not_found", "User was not found.")
    if session.get(BlockRecord, (me, user_id)) is None:
        session.add(BlockRecord(blocker_id=me, blocked_id=user_id))
    session.execute(delete(FollowRecord).where(or_(
        and_(FollowRecord.follower_id == me, FollowRecord.followed_id == user_id),
        and_(FollowRecord.follower_id == user_id, FollowRecord.followed_id == me))))
    session.commit()


@router.delete("/users/{user_id}/block", status_code=status.HTTP_204_NO_CONTENT)
def unblock(user_id: str, user: Me, session: Db) -> None:
    session.execute(delete(BlockRecord).where(BlockRecord.blocker_id == user["id"], BlockRecord.blocked_id == user_id))
    session.commit()
