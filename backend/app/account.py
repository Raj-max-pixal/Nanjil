"""Deleting your own account, with everything in it, straight away."""

import shutil
from typing import Annotated

from fastapi import APIRouter, Depends, status
from pydantic import BaseModel, Field
from sqlalchemy import String, cast, delete, func, or_, select, update
from sqlalchemy.orm import Session

from .board import _erase as erase_board_post
from .db import get_session
from .food_share import release as release_food
from .media_service import MEDIA_ROOT
from .models import (
    AlertRecord,
    BlockRecord,
    JobApplicationRecord,
    JobRecord,
    PasswordResetRecord,
    TwoFactorRecord,
    PollVoteRecord,
    RentalRecord,
    PhoneRecord,
    BoardPostRecord,
    CharityRecord,
    FoodGiftRecord,
    CityPersonRecord,
    ComplaintRecord,
    IdentityRecord,
    PlaceRecord,
    PlantedTreeRecord,
    PlasticPledgeRecord,
    UserProfileRecord,
    ChatMessageRecord,
    PresenceRecord,
    SalonBookingRecord,
    SalonRecord,
    SalonServiceRecord,
    ServiceProviderRecord,
    SpotPhotoRecord,
    UserRecord,
)
from .problems import ProblemRepository, _error
from .ratelimit import login_limiter
from .salons import CATALOG, EDUCATION, OPEN, SHOPS, TRAVEL, now_ist, seed_salons
from .security import get_current_user, password_hash
from .spot_photos import SpotPhotoRepository

LISTED = {item["id"] for item in (*CATALOG, *SHOPS, *TRAVEL, *EDUCATION)}
BLANK = dict(address="", phone="", serves="", about="", hours=None, hours_note="", website="", source_url="", prices_from=None,
             fssai="", status="approved", review_note=None, taking_bookings=False, auto_confirm=False, chairs=1, links={}, facts={})
router = APIRouter(prefix="/api/v1")
Me = Annotated[dict, Depends(get_current_user)]
Db = Annotated[Session, Depends(get_session)]


class BeforeDeleting(BaseModel):
    needs_password: bool
    # Bookings and orders that other people are still counting on.
    open_bookings: int
    staff: bool


class DeleteAccount(BaseModel):
    username: str = Field(max_length=60)
    password: str = Field(default="", max_length=200)


def check(session: Session, user: dict) -> BeforeDeleting:
    mine = select(SalonRecord.id).where(SalonRecord.owner_id == user["id"])
    waiting = session.scalar(select(func.count()).select_from(SalonBookingRecord).where(
        SalonBookingRecord.status.in_(OPEN), func.coalesce(SalonBookingRecord.end_day, SalonBookingRecord.day) >= now_ist().date(),
        or_(SalonBookingRecord.customer_id == user["id"], SalonBookingRecord.salon_id.in_(mine))))
    social = session.scalar(select(func.count()).select_from(IdentityRecord).where(IdentityRecord.user_id == user["id"]))
    return BeforeDeleting(needs_password=not social, open_bookings=waiting, staff=set(user["roles"]) != {"citizen"})


def erase(session: Session, user_id: str) -> None:
    """Everything that is not removed by the database itself when the account goes."""
    photos = SpotPhotoRepository(session)
    for photo in session.scalars(select(SpotPhotoRecord).where(SpotPhotoRecord.user_id == user_id)).all():
        photos._show(photo, False)
        session.delete(photo)
    session.execute(delete(CityPersonRecord).where(CityPersonRecord.user_id == user_id))
    problems = ProblemRepository(session, None)
    for problem in session.scalars(select(ComplaintRecord).where(ComplaintRecord.reporter_id == user_id)).all():
        problems._erase(problem, "deleted")
        problem.reporter_id, problem.show_name = None, False
    for post in session.scalars(select(BoardPostRecord).where(BoardPostRecord.author_id == user_id)).all():
        erase_board_post(session, post)
    for charity in session.scalars(select(CharityRecord).where(CharityRecord.owner_id == user_id)).all():
        release_food(session, charity)
        session.delete(charity)
    session.execute(delete(FoodGiftRecord).where(FoodGiftRecord.donor_id == user_id))
    session.execute(delete(PlantedTreeRecord).where(PlantedTreeRecord.user_id == user_id))
    session.execute(delete(PlasticPledgeRecord).where(PlasticPledgeRecord.user_id == user_id))
    session.execute(delete(UserProfileRecord).where(UserProfileRecord.user_id == user_id))
    session.execute(delete(ChatMessageRecord).where(or_(ChatMessageRecord.sender_id == user_id, ChatMessageRecord.recipient_id == user_id)))
    session.execute(delete(PresenceRecord).where(PresenceRecord.user_id == user_id))
    session.execute(delete(BlockRecord).where(or_(BlockRecord.blocker_id == user_id, BlockRecord.blocked_id == user_id)))
    session.execute(delete(PollVoteRecord).where(PollVoteRecord.user_id == user_id))
    session.execute(delete(TwoFactorRecord).where(TwoFactorRecord.user_id == user_id))
    session.execute(delete(PasswordResetRecord).where(PasswordResetRecord.user_id == user_id))
    session.execute(delete(JobApplicationRecord).where(or_(JobApplicationRecord.user_id == user_id,
        JobApplicationRecord.job_id.in_(select(JobRecord.id).where(JobRecord.posted_by == user_id)))))
    session.execute(delete(JobRecord).where(JobRecord.posted_by == user_id))
    session.execute(delete(RentalRecord).where(RentalRecord.posted_by == user_id))
    session.execute(delete(PhoneRecord).where(PhoneRecord.user_id == user_id))
    # Their name also stands in alerts other people got.
    session.execute(delete(AlertRecord).where(AlertRecord.code.in_(("message", "follow")), cast(AlertRecord.data, String).contains(user_id)))
    # A shop they added goes with its items, orders and photos. One that was already
    # listed here goes back to its listing, and keeps the reviews others wrote.
    for salon in session.scalars(select(SalonRecord).where(SalonRecord.owner_id == user_id)).all():
        items = [f"item:{i}" for i in session.scalars(select(SalonServiceRecord.id).where(SalonServiceRecord.salon_id == salon.id))]
        session.execute(delete(SpotPhotoRecord).where(SpotPhotoRecord.spot_id.in_([f"salon:{salon.id}", *items])))
        if salon.id not in LISTED:
            session.delete(salon)
            continue
        session.execute(delete(SalonServiceRecord).where(SalonServiceRecord.salon_id == salon.id))
        salon.owner_id = None
        for name, empty in BLANK.items():
            setattr(salon, name, empty)
    session.execute(delete(PlaceRecord).where(PlaceRecord.submitted_by == user_id, PlaceRecord.status != "approved"))
    session.execute(update(PlaceRecord).where(PlaceRecord.submitted_by == user_id).values(submitted_by=None))
    session.execute(update(ServiceProviderRecord).where(ServiceProviderRecord.provider_user_id == user_id).values(
        provider_user_id=None, name="Former provider", description="", is_available=False, is_verified=False))
    session.flush()
    session.execute(delete(UserRecord).where(UserRecord.id == user_id))
    session.commit()
    shutil.rmtree(MEDIA_ROOT / user_id, ignore_errors=True)
    seed_salons(session)


@router.get("/users/me/deletion", response_model=BeforeDeleting)
def before_deleting(user: Me, session: Db) -> BeforeDeleting:
    return check(session, user)


@router.post("/users/me/deletion", status_code=status.HTTP_204_NO_CONTENT, dependencies=[Depends(login_limiter)])
def delete_account(payload: DeleteAccount, user: Me, session: Db) -> None:
    before = check(session, user)
    if before.staff:
        raise _error(409, "staff_account", "This account has a staff role. Another administrator must remove the role first.")
    if before.open_bookings:
        raise _error(409, "open_bookings", "Finish or cancel your open bookings and orders first. Someone is counting on them.")
    if payload.username.strip().lstrip("@").lower() != user["username"].lower():
        raise _error(422, "wrong_username", "The username does not match.")
    # Not 401: the app would take that as an expired sign-in.
    if before.needs_password and not password_hash.verify(payload.password, session.get(UserRecord, user["id"]).password_hash):
        raise _error(403, "wrong_password", "That password is not right.")
    erase(session, user["id"])
