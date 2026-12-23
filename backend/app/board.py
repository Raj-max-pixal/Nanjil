"""Lost and found, and requests for blood.

Answers are private: only the person who posted reads them. Phone numbers never
appear in the public part. Donors are never listed; they only get an alert when
their blood group is needed, and decide themselves whether to answer.
"""

import re
from datetime import UTC, date, datetime, timedelta
from typing import Annotated, Literal
from uuid import uuid4

from fastapi import APIRouter, Depends, status
from pydantic import BaseModel, Field, field_validator, model_validator
from sqlalchemy import and_, delete, func, or_, select
from sqlalchemy.orm import Session

from .alerts import moderators, notify
from .db import get_session
from .models import BloodDonorRecord, BoardPostRecord, BoardReplyRecord, ContentReportRecord, SpotPhotoRecord, UserRecord
from .problems import HIDE_AFTER, Flag, Verdict, _can_moderate, _error, no_phone_number
from .ratelimit import board_limiter, board_reply_limiter, report_limiter
from .salons import clean_phone, now_ist
from .security import get_current_user, get_optional_user, require_permission
from .trust import add_audit

router = APIRouter(prefix="/api/v1")
Me = Annotated[dict, Depends(get_current_user)]
Viewer = Annotated[dict | None, Depends(get_optional_user)]
Moderator = Annotated[dict, Depends(require_permission("moderation:manage"))]
Db = Annotated[Session, Depends(get_session)]

BloodGroup = Literal["A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-"]
KEEP_ITEMS = 60
KEEP_AFTER = 30
MAX_OPEN = {"blood": 2, "lost": 10, "found": 10}
LONG_NUMBER = re.compile(r"(?<!\d)\d(?:[\s-]?\d){11,15}(?!\d)")


class NewPost(BaseModel):
    kind: Literal["lost", "found", "blood"]
    category: Literal["", "phone", "wallet", "documents", "bag", "keys", "jewellery", "vehicle", "pet", "other"] = ""
    title: str = Field(default="", max_length=100)
    details: str = Field(default="", max_length=800)
    town: str = Field(min_length=2, max_length=80)
    place: str = Field(min_length=3, max_length=160)
    day: date
    blood_group: BloodGroup | None = None
    units: int = Field(default=0, ge=0, le=10)
    phone: str = Field(default="", max_length=20)

    @model_validator(mode="after")
    def complete(self):
        self.title, self.details, self.place, self.town = (x.strip() for x in (self.title, self.details, self.place, self.town))
        today = now_ist().date()
        if len(self.place) < 3 or len(self.town) < 2:
            raise ValueError("Write the place.")
        if self.kind == "blood":
            if self.blood_group is None or self.units < 1:
                raise ValueError("Choose the blood group and how many units.")
            if not today <= self.day <= today + timedelta(days=14):
                raise ValueError("Choose a day in the next two weeks.")
            self.phone, self.category, self.title = clean_phone(self.phone, mobile=True), "", ""
        else:
            if len(self.title) < 4 or not self.category:
                raise ValueError("Say what it is.")
            if not today - timedelta(days=KEEP_ITEMS) <= self.day <= today:
                raise ValueError("Choose the day it was lost or found.")
            self.phone, self.blood_group, self.units = "", None, 0
        return self


class NewReply(BaseModel):
    note: str = Field(default="", max_length=500)
    phone: str = Field(max_length=20)

    @field_validator("phone")
    @classmethod
    def mobile(cls, v: str) -> str:
        return clean_phone(v, mobile=True)


class Reply(BaseModel):
    name: str
    note: str
    phone: str
    created_at: datetime


class Post(BaseModel):
    id: str
    kind: str
    category: str
    title: str
    details: str
    town: str
    place: str
    day: date
    blood_group: str
    units: int
    photo_url: str | None
    closed: bool
    ended: bool
    hidden: str
    mine: bool
    replied: bool
    replies: int
    created_at: datetime


class PostDetail(Post):
    # Filled only for the person who posted.
    answers: list[Reply]
    alerted: int | None
    # Blood only, and only for someone who offered.
    contact_name: str
    contact_phone: str


class Donor(BaseModel):
    blood_group: BloodGroup | None


class JoinDonors(BaseModel):
    blood_group: BloodGroup
    adult: Literal[True]


class Flagged(BaseModel):
    id: str
    title: str
    body: str
    person: str
    reasons: list[str]


def purge(session: Session) -> None:
    """Old posts go for good, with the answers and phone numbers in them."""
    today = now_ist().date()
    old = or_(and_(BoardPostRecord.kind == "blood", BoardPostRecord.day < today - timedelta(days=KEEP_AFTER)),
              BoardPostRecord.created_at < datetime.now(UTC) - timedelta(days=KEEP_ITEMS + KEEP_AFTER))
    for post in session.scalars(select(BoardPostRecord).where(old)).all():
        _erase(session, post)
    session.commit()


def _erase(session: Session, post: BoardPostRecord) -> None:
    session.execute(delete(BoardReplyRecord).where(BoardReplyRecord.post_id == post.id))
    session.execute(delete(SpotPhotoRecord).where(SpotPhotoRecord.spot_id == f"board:{post.id}"))
    session.delete(post)


def _name(post: BoardPostRecord) -> str:
    return f"{post.blood_group}, {post.place}" if post.kind == "blood" else post.title


def _ended(post: BoardPostRecord) -> bool:
    if post.kind == "blood":
        return post.day < now_ist().date()
    made = post.created_at if post.created_at.tzinfo else post.created_at.replace(tzinfo=UTC)
    return made < datetime.now(UTC) - timedelta(days=KEEP_ITEMS)


class BoardRepository:
    def __init__(self, session: Session, viewer: dict | None):
        self.session = session
        self.viewer = viewer
        self.me = viewer["id"] if viewer else None

    def _get(self, post_id: str) -> BoardPostRecord:
        p = self.session.get(BoardPostRecord, post_id)
        if p is None or (p.hidden and p.author_id != self.me and not _can_moderate(self.viewer)):
            raise _error(404, "post_not_found", "This post is not here any more.")
        return p

    def _open(self, post_id: str) -> BoardPostRecord:
        p = self._get(post_id)
        if p.hidden:
            raise _error(409, "post_hidden", "This post is hidden while a moderator checks it.")
        if p.closed or _ended(p):
            raise _error(409, "post_closed", "This one is already closed.")
        return p

    def _rows(self, posts: list[BoardPostRecord]) -> list[dict]:
        ids = [p.id for p in posts]
        counts = dict(self.session.execute(select(BoardReplyRecord.post_id, func.count()).where(
            BoardReplyRecord.post_id.in_(ids)).group_by(BoardReplyRecord.post_id)).all())
        answered = set(self.session.scalars(select(BoardReplyRecord.post_id).where(
            BoardReplyRecord.post_id.in_(ids), BoardReplyRecord.user_id == self.me))) if self.me else set()
        fields = ("id", "kind", "category", "title", "details", "town", "place", "day", "blood_group", "units", "photo_url", "closed", "hidden", "created_at")
        return [{**{f: getattr(p, f) for f in fields}, "ended": _ended(p), "mine": self.me is not None and p.author_id == self.me,
                 "replied": p.id in answered, "replies": counts.get(p.id, 0)} for p in posts]

    def feed(self, kind: str | None, mine: bool) -> list[Post]:
        query = select(BoardPostRecord).limit(300)
        if mine:
            query = query.where(BoardPostRecord.author_id == self.me).order_by(BoardPostRecord.created_at.desc())
        else:
            query = query.where(BoardPostRecord.hidden == "", BoardPostRecord.closed.is_(False))
            if kind == "blood":
                query = query.where(BoardPostRecord.kind == "blood", BoardPostRecord.day >= now_ist().date()).order_by(BoardPostRecord.day, BoardPostRecord.created_at)
            else:
                query = query.where(BoardPostRecord.kind.in_((kind,) if kind else ("lost", "found")),
                                    BoardPostRecord.created_at >= datetime.now(UTC) - timedelta(days=KEEP_ITEMS)).order_by(BoardPostRecord.created_at.desc())
        return [Post(**row) for row in self._rows(list(self.session.scalars(query)))]

    def detail(self, post_id: str) -> PostDetail:
        p = self._get(post_id)
        row = self._rows([p])[0]
        answers = []
        if row["mine"]:
            answers = [Reply(name=name, note=r.note, phone=r.phone, created_at=r.created_at) for r, name in self.session.execute(
                select(BoardReplyRecord, UserRecord.full_name).join(UserRecord, UserRecord.id == BoardReplyRecord.user_id)
                .where(BoardReplyRecord.post_id == p.id).order_by(BoardReplyRecord.created_at))]
        told = p.kind == "blood" and row["replied"] and not p.closed and not p.hidden
        author = self.session.get(UserRecord, p.author_id) if told else None
        return PostDetail(**row, answers=answers, alerted=p.alerted if row["mine"] else None,
                          contact_name=author.full_name if author else "", contact_phone=p.phone if told else "")

    def add(self, data: NewPost) -> PostDetail:
        for text in (data.title, data.details, data.place):
            no_phone_number(text)
            if LONG_NUMBER.search(text):
                raise _error(422, "id_number", "Take out the card or ID number. Everyone can read this.")
        purge(self.session)
        waiting = [p for p in self.session.scalars(select(BoardPostRecord).where(
            BoardPostRecord.author_id == self.me, BoardPostRecord.kind == data.kind, BoardPostRecord.closed.is_(False))) if not _ended(p)]
        if len(waiting) >= MAX_OPEN[data.kind]:
            raise _error(409, "too_many_open", "Close one of your open posts first.")
        p = BoardPostRecord(id=str(uuid4()), author_id=self.me, **{**data.model_dump(), "blood_group": data.blood_group or ""})
        donors: list[str] = []
        if p.kind == "blood":
            donors = list(self.session.scalars(select(BloodDonorRecord.user_id).where(
                BloodDonorRecord.blood_group == p.blood_group, BloodDonorRecord.user_id != self.me)))
            p.alerted = len(donors)
        self.session.add(p)
        self.session.commit()
        if p.kind == "blood":
            notify(self.session, donors, "blood_needed", id=p.id, what=_name(p))
            notify(self.session, [m for m in moderators(self.session) if m not in (*donors, self.me)], "blood_check", id=p.id, what=_name(p))
        return self.detail(p.id)

    def reply(self, post_id: str, data: NewReply) -> PostDetail:
        p = self._open(post_id)
        if p.author_id == self.me:
            raise _error(409, "own_post", "This is your own post.")
        note = data.note.strip()
        if p.kind != "blood" and len(note) < 10:
            raise _error(422, "say_more", "Describe it or say where you saw it, in at least 10 letters.")
        before = self.session.get(BoardReplyRecord, (p.id, self.me))
        if before is None:
            self.session.add(BoardReplyRecord(post_id=p.id, user_id=self.me, note=note, phone=data.phone))
        else:
            before.note, before.phone = note, data.phone
        self.session.commit()
        if before is None:
            notify(self.session, [p.author_id], "blood_offer" if p.kind == "blood" else "board_reply", id=p.id, what=_name(p))
        return self.detail(p.id)

    def withdraw(self, post_id: str) -> PostDetail:
        self.session.execute(delete(BoardReplyRecord).where(BoardReplyRecord.post_id == post_id, BoardReplyRecord.user_id == self.me))
        self.session.commit()
        return self.detail(post_id)

    def _own(self, post_id: str) -> BoardPostRecord:
        p = self._get(post_id)
        if p.author_id != self.me:
            raise _error(403, "not_yours", "Only the person who posted this can do that.")
        return p

    def close(self, post_id: str) -> PostDetail:
        """Done. The answers and phone numbers are not needed any more, so they go."""
        p = self._own(post_id)
        if p.closed:
            raise _error(409, "post_closed", "This one is already closed.")
        people = list(self.session.scalars(select(BoardReplyRecord.user_id).where(BoardReplyRecord.post_id == p.id)))
        self.session.execute(delete(BoardReplyRecord).where(BoardReplyRecord.post_id == p.id))
        p.closed, p.phone = True, ""
        self.session.commit()
        notify(self.session, people, "blood_done" if p.kind == "blood" else "board_done", id=p.id, what=_name(p))
        return self.detail(p.id)

    def delete(self, post_id: str) -> None:
        _erase(self.session, self._own(post_id))
        self.session.commit()

    # -- moderation ---------------------------------------------------------------
    def _reports(self, post_id: str):
        return (ContentReportRecord.target_type == "board", ContentReportRecord.target_id == post_id, ContentReportRecord.status == "open")

    def flag(self, post_id: str, reason: str) -> None:
        p = self._get(post_id)
        if p.author_id == self.me:
            raise _error(409, "own_post", "This is yours. You can delete it instead.")
        if self.session.scalar(select(ContentReportRecord.id).where(*self._reports(p.id)[:2], ContentReportRecord.reporter_id == self.me)):
            raise _error(409, "duplicate", "You have already reported this. A moderator will look.")
        self.session.add(ContentReportRecord(id=str(uuid4()), reporter_id=self.me, target_type="board", target_id=p.id, reason=reason))
        self.session.flush()
        waiting = self.session.scalar(select(func.count()).select_from(ContentReportRecord).where(*self._reports(p.id)))
        if waiting >= HIDE_AFTER:
            p.hidden = "reported"
        self.session.commit()
        if waiting in (1, HIDE_AFTER):
            notify(self.session, moderators(self.session), "board_flagged", what=_name(p))

    def flagged(self) -> list[Flagged]:
        reasons: dict[str, list[str]] = {}
        for x in self.session.scalars(select(ContentReportRecord).where(
                ContentReportRecord.status == "open", ContentReportRecord.target_type == "board").order_by(ContentReportRecord.created_at)):
            reasons.setdefault(x.target_id, []).append(x.reason)
        found = []
        for post_id, why in reasons.items():
            p = self.session.get(BoardPostRecord, post_id)
            person = self.session.get(UserRecord, p.author_id) if p else None
            if person is not None and p.hidden != "removed":
                found.append(Flagged(id=p.id, title=f"{p.kind.capitalize()}: {_name(p)}", body=f"{p.details}\n{p.place}, {p.town}".strip(),
                                     person=f"{person.full_name} (@{person.username})", reasons=why))
        return found

    def decide(self, post_id: str, remove: bool) -> None:
        p = self.session.get(BoardPostRecord, post_id)
        if p is None or p.hidden == "removed":
            raise _error(404, "post_not_found", "This post is not here any more.")
        for x in self.session.scalars(select(ContentReportRecord).where(*self._reports(p.id))):
            x.status, x.reviewer_id, x.reviewed_at = "actioned" if remove else "dismissed", self.me, datetime.now(UTC)
        what, p.hidden = _name(p), "removed" if remove else ""
        if remove:
            p.closed, p.details, p.phone, p.photo_url = True, "", "", None
            self.session.execute(delete(BoardReplyRecord).where(BoardReplyRecord.post_id == p.id))
            self.session.execute(delete(SpotPhotoRecord).where(SpotPhotoRecord.spot_id == f"board:{p.id}"))
        add_audit(self.session, self.me, f"board.{'removed' if remove else 'kept'}", "board", p.id)
        self.session.commit()
        if remove:
            notify(self.session, [p.author_id], "board_removed", what=what)


@router.get("/board", response_model=list[Post])
def list_board(viewer: Viewer, session: Db, kind: Literal["lost", "found", "blood"] | None = None) -> list[Post]:
    return BoardRepository(session, viewer).feed(kind, mine=False)


@router.get("/board/mine", response_model=list[Post])
def my_board(user: Me, session: Db) -> list[Post]:
    return BoardRepository(session, user).feed(None, mine=True)


@router.post("/board", response_model=PostDetail, status_code=status.HTTP_201_CREATED, dependencies=[Depends(board_limiter)])
def add_to_board(payload: NewPost, user: Me, session: Db) -> PostDetail:
    return BoardRepository(session, user).add(payload)


@router.get("/board/{post_id}", response_model=PostDetail)
def one_board_post(post_id: str, viewer: Viewer, session: Db) -> PostDetail:
    return BoardRepository(session, viewer).detail(post_id)


@router.delete("/board/{post_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_board_post(post_id: str, user: Me, session: Db) -> None:
    BoardRepository(session, user).delete(post_id)


@router.post("/board/{post_id}/close", response_model=PostDetail)
def close_board_post(post_id: str, user: Me, session: Db) -> PostDetail:
    return BoardRepository(session, user).close(post_id)


@router.post("/board/{post_id}/reply", response_model=PostDetail, dependencies=[Depends(board_reply_limiter)])
def reply_on_board(post_id: str, payload: NewReply, user: Me, session: Db) -> PostDetail:
    return BoardRepository(session, user).reply(post_id, payload)


@router.delete("/board/{post_id}/reply", response_model=PostDetail)
def withdraw_reply(post_id: str, user: Me, session: Db) -> PostDetail:
    return BoardRepository(session, user).withdraw(post_id)


@router.post("/board/{post_id}/flag", status_code=status.HTTP_204_NO_CONTENT, dependencies=[Depends(report_limiter)])
def flag_board_post(post_id: str, payload: Flag, user: Me, session: Db) -> None:
    BoardRepository(session, user).flag(post_id, payload.reason)


@router.get("/admin/board-flags", response_model=list[Flagged])
def flagged_board(user: Moderator, session: Db) -> list[Flagged]:
    return BoardRepository(session, user).flagged()


@router.post("/admin/board-flags/{post_id}", status_code=status.HTTP_204_NO_CONTENT)
def decide_board(post_id: str, payload: Verdict, user: Moderator, session: Db) -> None:
    BoardRepository(session, user).decide(post_id, payload.remove)


@router.get("/blood-donor", response_model=Donor)
def my_donor_place(user: Me, session: Db) -> Donor:
    r = session.get(BloodDonorRecord, user["id"])
    return Donor(blood_group=r.blood_group if r else None)


@router.put("/blood-donor", response_model=Donor)
def join_donors(payload: JoinDonors, user: Me, session: Db) -> Donor:
    session.merge(BloodDonorRecord(user_id=user["id"], blood_group=payload.blood_group, created_at=datetime.now(UTC)))
    session.commit()
    return Donor(blood_group=payload.blood_group)


@router.delete("/blood-donor", response_model=Donor)
def leave_donors(user: Me, session: Db) -> Donor:
    session.execute(delete(BloodDonorRecord).where(BloodDonorRecord.user_id == user["id"]))
    session.commit()
    return Donor(blood_group=None)
