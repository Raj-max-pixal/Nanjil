"""Public profiles: who someone is, their posts, and who follows whom.

A tick is never self-claimed: an administrator approves it (see trust.py).
"""

from typing import Annotated

from fastapi import APIRouter, Depends, Query, status
from pydantic import BaseModel, Field
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from .db import get_session
from .models import FollowRecord, PostRecord, UserProfileRecord, UserRecord
from .problems import _error, no_phone_number
from .repositories import CommunityRepository
from .schemas import Author, Post
from .security import get_current_user, get_optional_user

router = APIRouter(prefix="/api/v1")
Me = Annotated[dict, Depends(get_current_user)]
Viewer = Annotated[dict | None, Depends(get_optional_user)]
Db = Annotated[Session, Depends(get_session)]


class PublicProfile(BaseModel):
    user: Author
    bio: str
    avatar_url: str | None
    posts: int
    followers: int
    following: int
    followed_by_viewer: bool
    mine: bool


class Bio(BaseModel):
    bio: str = Field(max_length=160)


def _person(session: Session, user_id: str) -> UserRecord:
    record = session.get(UserRecord, user_id)
    if record is None or not record.is_active:
        raise _error(status.HTTP_404_NOT_FOUND, "user_not_found", "That account was not found.")
    return record


def _profile(session: Session, user_id: str, viewer: dict | None) -> PublicProfile:
    record = _person(session, user_id)
    repo = CommunityRepository(session)
    counts = repo.profile_counts(user_id)
    extra = session.get(UserProfileRecord, user_id)
    viewer_id = viewer["id"] if viewer else None
    return PublicProfile(
        user=repo.author_schema(record), bio=extra.bio if extra else "", avatar_url=extra.avatar_url if extra else None,
        posts=counts["posts"], followers=counts["followers"], following=counts["following"],
        followed_by_viewer=bool(viewer_id and session.get(FollowRecord, (viewer_id, user_id))), mine=viewer_id == user_id)


@router.get("/users/{user_id}/profile", response_model=PublicProfile)
def profile(user_id: str, session: Db, viewer: Viewer) -> PublicProfile:
    return _profile(session, user_id, viewer)


@router.get("/users/{user_id}/posts", response_model=list[Post])
def their_posts(user_id: str, session: Db, viewer: Viewer, limit: Annotated[int, Query(ge=1, le=60)] = 60) -> list[Post]:
    _person(session, user_id)
    repo = CommunityRepository(session)
    rows = session.scalars(select(PostRecord).where(PostRecord.author_id == user_id).order_by(PostRecord.created_at.desc()).limit(limit))
    return [repo.post_schema(r, viewer["id"] if viewer else None) for r in rows]


def _people(session: Session, ids) -> list[Author]:
    rows = session.scalars(select(UserRecord).where(UserRecord.id.in_(ids), UserRecord.is_active.is_(True))
                           .order_by(func.lower(UserRecord.full_name)).limit(200))
    return [CommunityRepository.author_schema(r) for r in rows]


@router.get("/users/{user_id}/followers", response_model=list[Author])
def followers(user_id: str, session: Db, _: Me) -> list[Author]:
    _person(session, user_id)
    return _people(session, select(FollowRecord.follower_id).where(FollowRecord.followed_id == user_id))


@router.get("/users/{user_id}/following", response_model=list[Author])
def following(user_id: str, session: Db, _: Me) -> list[Author]:
    _person(session, user_id)
    return _people(session, select(FollowRecord.followed_id).where(FollowRecord.follower_id == user_id))


@router.put("/users/me/bio", response_model=PublicProfile)
def set_bio(payload: Bio, user: Me, session: Db) -> PublicProfile:
    record = session.get(UserProfileRecord, user["id"]) or UserProfileRecord(user_id=user["id"])
    record.bio = payload.bio.strip()
    no_phone_number(record.bio)
    session.add(record)
    session.commit()
    return _profile(session, user["id"], user)
