"""City problems people post for everyone to see, support, discuss and share.

A post is a community report: it does not reach a government office by itself.
The poster's name shows only if they asked for that. Anything several people
report is hidden at once and waits for a moderator.
"""

import re
from datetime import UTC, datetime
from typing import Annotated, Literal
from uuid import uuid4

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy import delete, func, select
from sqlalchemy.orm import Session

from .alerts import moderators, notify
from .db import get_session
from .models import (
    ComplaintHistoryRecord,
    ComplaintRecord,
    ContentReportRecord,
    ProblemCommentRecord,
    ProblemSupportRecord,
    SpotPhotoRecord,
    UserRecord,
)
from .ratelimit import problem_comment_limiter, report_limiter
from .security import PERMISSIONS, get_current_user, get_optional_user, require_permission
from .trust import add_audit

router = APIRouter(prefix="/api/v1")
Me = Annotated[dict, Depends(get_current_user)]
Viewer = Annotated[dict | None, Depends(get_optional_user)]
Moderator = Annotated[dict, Depends(require_permission("moderation:manage"))]
Db = Annotated[Session, Depends(get_session)]

HIDE_AFTER = 3
FIXED = ("resolved", "closed")
NOT_OPEN = (*FIXED, "rejected", "duplicate")
PHONE = re.compile(r"(?<!\d)(?:\+?91[\s-]?|0)?[6-9](?:[\s-]?\d){9}(?!\d)")


class Problem(BaseModel):
    id: str
    reference: str
    title: str
    category: str
    description: str
    locality: str
    status: str
    official: bool
    department: str | None
    latitude: float | None
    longitude: float | None
    photo_url: str | None
    name: str | None
    hidden: str
    mine: bool
    supports: int
    supported: bool
    comments: int
    created_at: datetime
    updated_at: datetime


class ProblemComment(BaseModel):
    id: str
    name: str
    body: str
    mine: bool
    created_at: datetime


class ProblemStep(BaseModel):
    status: str
    note: str | None
    created_at: datetime


class ProblemDetail(Problem):
    discussion: list[ProblemComment]
    steps: list[ProblemStep]


class NewComment(BaseModel):
    body: str = Field(min_length=1, max_length=800)


class Fixed(BaseModel):
    fixed: bool


class Flag(BaseModel):
    reason: Literal["spam", "harassment", "misinformation", "inappropriate", "other"]


class Flagged(BaseModel):
    kind: Literal["problem", "comment"]
    id: str
    problem_id: str
    title: str
    body: str
    person: str
    reasons: list[str]


class Verdict(BaseModel):
    remove: bool


def _error(code: int, name: str, message: str) -> HTTPException:
    return HTTPException(status_code=code, detail={"code": name, "message": message})


def no_phone_number(text: str) -> None:
    if PHONE.search(text):
        raise _error(422, "phone_number", "Take out the phone number. Everyone can read this.")


def _can_moderate(user: dict | None) -> bool:
    return user is not None and any("moderation:manage" in PERMISSIONS.get(r, set()) for r in user["roles"])


class ProblemRepository:
    def __init__(self, session: Session, viewer: dict | None):
        self.session = session
        self.viewer = viewer
        self.me = viewer["id"] if viewer else None

    def _get(self, problem_id: str) -> ComplaintRecord:
        r = self.session.get(ComplaintRecord, problem_id)
        # A hidden post is still visible to its author and to moderators.
        if r is None or r.hidden == "deleted" or (r.hidden and not (self.me and r.reporter_id == self.me) and not _can_moderate(self.viewer)):
            raise _error(404, "problem_not_found", "This problem is not here any more.")
        return r

    def _public(self, problem_id: str) -> ComplaintRecord:
        r = self._get(problem_id)
        if r.hidden:
            raise _error(409, "problem_hidden", "This post is hidden while a moderator checks it.")
        return r

    def _counts(self, model, ids: list[str], *where) -> dict[str, int]:
        return dict(self.session.execute(
            select(model.problem_id, func.count()).where(model.problem_id.in_(ids), *where).group_by(model.problem_id)).all())

    def _rows(self, records: list[ComplaintRecord]) -> list[dict]:
        ids = [r.id for r in records]
        supports = self._counts(ProblemSupportRecord, ids)
        comments = self._counts(ProblemCommentRecord, ids, ProblemCommentRecord.hidden == "")
        backed = set(self.session.scalars(select(ProblemSupportRecord.problem_id).where(
            ProblemSupportRecord.problem_id.in_(ids), ProblemSupportRecord.user_id == self.me))) if self.me else set()
        named = {r.reporter_id for r in records if r.show_name and r.reporter_id}
        names = dict(self.session.execute(select(UserRecord.id, UserRecord.full_name).where(UserRecord.id.in_(named))).all())
        return [dict(
            id=r.id, reference=r.reference, title=r.title, category=r.category, description=r.description, locality=r.locality,
            status=r.status, official=r.acknowledgement == "officially_acknowledged", department=r.department, latitude=r.latitude,
            longitude=r.longitude, photo_url=r.photo_url, name=names.get(r.reporter_id) if r.show_name else None, hidden=r.hidden,
            mine=self.me is not None and r.reporter_id == self.me, supports=supports.get(r.id, 0), supported=r.id in backed,
            comments=comments.get(r.id, 0), created_at=r.created_at, updated_at=r.updated_at) for r in records]

    def feed(self, mine: bool) -> list[Problem]:
        query = select(ComplaintRecord).order_by(ComplaintRecord.created_at.desc()).limit(300)
        query = query.where(ComplaintRecord.reporter_id == self.me, ComplaintRecord.hidden != "deleted") if mine else query.where(ComplaintRecord.hidden == "")
        return [Problem(**row) for row in self._rows(list(self.session.scalars(query)))]

    def detail(self, problem_id: str) -> ProblemDetail:
        r = self._get(problem_id)
        talk = self.session.execute(
            select(ProblemCommentRecord, UserRecord.full_name).join(UserRecord, UserRecord.id == ProblemCommentRecord.author_id)
            .where(ProblemCommentRecord.problem_id == r.id, ProblemCommentRecord.hidden == "")
            .order_by(ProblemCommentRecord.created_at).limit(300)).all()
        steps = self.session.scalars(select(ComplaintHistoryRecord).where(ComplaintHistoryRecord.complaint_id == r.id)
                                     .order_by(ComplaintHistoryRecord.created_at)).all()
        return ProblemDetail(
            **self._rows([r])[0],
            discussion=[ProblemComment(id=c.id, name=name, body=c.body, mine=c.author_id == self.me, created_at=c.created_at) for c, name in talk],
            steps=[ProblemStep(status=s.to_status, note=s.public_note, created_at=s.created_at) for s in steps])

    def support(self, problem_id: str, on: bool) -> ProblemDetail:
        r = self._public(problem_id)
        if on and r.reporter_id == self.me:
            raise _error(409, "own_problem", "This is your own post, so you are already counted.")
        if on:
            self.session.merge(ProblemSupportRecord(problem_id=r.id, user_id=self.me, created_at=datetime.now(UTC)))
        else:
            self.session.execute(delete(ProblemSupportRecord).where(
                ProblemSupportRecord.problem_id == r.id, ProblemSupportRecord.user_id == self.me))
        self.session.commit()
        return self.detail(r.id)

    def comment(self, problem_id: str, body: str) -> ProblemDetail:
        r = self._public(problem_id)
        body = body.strip()
        if not body:
            raise _error(422, "empty_comment", "Write something first.")
        no_phone_number(body)
        self.session.add(ProblemCommentRecord(id=str(uuid4()), problem_id=r.id, author_id=self.me, body=body))
        self.session.commit()
        if r.reporter_id != self.me:
            notify(self.session, [r.reporter_id], "problem_comment", id=r.id, what=r.title)
        return self.detail(r.id)

    def delete_comment(self, problem_id: str, comment_id: str) -> ProblemDetail:
        c = self.session.get(ProblemCommentRecord, comment_id)
        if c is None or c.problem_id != problem_id or c.author_id != self.me:
            raise _error(404, "comment_not_found", "This comment is not here any more.")
        self.session.delete(c)
        self.session.commit()
        return self.detail(problem_id)

    def fixed(self, problem_id: str, fixed: bool) -> ProblemDetail:
        r = self._public(problem_id)
        if r.reporter_id != self.me:
            raise _error(403, "not_yours", "Only the person who posted this can mark it.")
        if r.status in ("rejected", "duplicate") or fixed == (r.status in FIXED):
            raise _error(409, "no_change", "This is already marked.")
        before, r.status = r.status, "resolved" if fixed else "reopened"
        r.updated_at = datetime.now(UTC)
        self.session.add(ComplaintHistoryRecord(complaint_id=r.id, from_status=before, to_status=r.status, actor_id=self.me, public_note=None))
        self.session.commit()
        people = list(self.session.scalars(select(ProblemSupportRecord.user_id).where(ProblemSupportRecord.problem_id == r.id)))
        notify(self.session, people, "problem_fixed" if fixed else "problem_reopened", id=r.id, what=r.title)
        return self.detail(r.id)

    def delete(self, problem_id: str) -> None:
        r = self._get(problem_id)
        if r.reporter_id != self.me:
            raise _error(404, "problem_not_found", "This problem is not here any more.")
        self._erase(r, "deleted")
        self.session.commit()

    def _erase(self, r: ComplaintRecord, how: str) -> None:
        """The words, photo, pin and comments go; only the reference number stays."""
        r.hidden, r.status = how, "closed"
        r.title, r.description, r.photo_url, r.latitude, r.longitude = "Removed", "", None, None, None
        for model in (ProblemCommentRecord, ProblemSupportRecord):
            self.session.execute(delete(model).where(model.problem_id == r.id))
        self.session.execute(delete(SpotPhotoRecord).where(SpotPhotoRecord.spot_id == f"report:{r.id}"))

    # -- moderation ---------------------------------------------------------------
    def flag(self, kind: str, target_id: str, reason: str) -> None:
        if kind == "problem":
            r, owner = self._public(target_id), "reporter_id"
            title = r.title
        else:
            r, owner = self.session.get(ProblemCommentRecord, target_id), "author_id"
            if r is None or r.hidden:
                raise _error(404, "comment_not_found", "This comment is not here any more.")
            title = r.body[:80]
        if getattr(r, owner) == self.me:
            raise _error(409, "own_post", "This is yours. You can delete it instead.")
        target = "problem" if kind == "problem" else "problem_comment"
        mine = (ContentReportRecord.target_type == target, ContentReportRecord.target_id == target_id)
        if self.session.scalar(select(ContentReportRecord.id).where(*mine, ContentReportRecord.reporter_id == self.me)):
            raise _error(409, "duplicate", "You have already reported this. A moderator will look.")
        self.session.add(ContentReportRecord(id=str(uuid4()), reporter_id=self.me, target_type=target, target_id=target_id, reason=reason))
        self.session.flush()
        waiting = self.session.scalar(select(func.count()).select_from(ContentReportRecord).where(*mine, ContentReportRecord.status == "open"))
        if waiting >= HIDE_AFTER:
            r.hidden = "reported"
        self.session.commit()
        if waiting in (1, HIDE_AFTER):
            notify(self.session, moderators(self.session), "problem_flagged", what=title)

    def flagged(self) -> list[Flagged]:
        reasons: dict[tuple[str, str], list[str]] = {}
        for x in self.session.scalars(select(ContentReportRecord).where(
                ContentReportRecord.status == "open", ContentReportRecord.target_type.in_(("problem", "problem_comment")))
                .order_by(ContentReportRecord.created_at)):
            reasons.setdefault((x.target_type, x.target_id), []).append(x.reason)
        found = []
        for (target, target_id), why in reasons.items():
            r = self.session.get(ComplaintRecord if target == "problem" else ProblemCommentRecord, target_id)
            if r is None or r.hidden in ("removed", "deleted"):
                continue
            person = self.session.get(UserRecord, r.reporter_id if target == "problem" else r.author_id)
            found.append(Flagged(
                kind="problem" if target == "problem" else "comment", id=r.id, problem_id=r.id if target == "problem" else r.problem_id,
                title=r.title if target == "problem" else "Comment", body=r.description if target == "problem" else r.body,
                person=f"{person.full_name} (@{person.username})" if person else "Deleted account", reasons=why))
        return found

    def decide(self, kind: str, target_id: str, remove: bool) -> None:
        r = self.session.get(ComplaintRecord if kind == "problem" else ProblemCommentRecord, target_id)
        if r is None or r.hidden in ("removed", "deleted"):
            raise _error(404, "not_found", "This is not here any more.")
        target = "problem" if kind == "problem" else "problem_comment"
        owner, what = (r.reporter_id, r.title) if kind == "problem" else (r.author_id, r.body[:80])
        for x in self.session.scalars(select(ContentReportRecord).where(
                ContentReportRecord.target_type == target, ContentReportRecord.target_id == target_id, ContentReportRecord.status == "open")):
            x.status, x.reviewer_id, x.reviewed_at = "actioned" if remove else "dismissed", self.me, datetime.now(UTC)
        if not remove:
            r.hidden = ""
        elif kind == "problem":
            self._erase(r, "removed")
        else:
            r.hidden, r.body = "removed", ""
        add_audit(self.session, self.me, f"{target}.{'removed' if remove else 'kept'}", target, target_id)
        self.session.commit()
        if remove:
            notify(self.session, [owner], "problem_removed", what=what)


@router.get("/problems", response_model=list[Problem])
def list_problems(viewer: Viewer, session: Db) -> list[Problem]:
    return ProblemRepository(session, viewer).feed(mine=False)


@router.get("/problems/mine", response_model=list[Problem])
def my_problems(user: Me, session: Db) -> list[Problem]:
    return ProblemRepository(session, user).feed(mine=True)


@router.get("/problems/{problem_id}", response_model=ProblemDetail)
def one_problem(problem_id: str, viewer: Viewer, session: Db) -> ProblemDetail:
    return ProblemRepository(session, viewer).detail(problem_id)


@router.delete("/problems/{problem_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_problem(problem_id: str, user: Me, session: Db) -> None:
    ProblemRepository(session, user).delete(problem_id)


@router.post("/problems/{problem_id}/support", response_model=ProblemDetail)
def support_problem(problem_id: str, user: Me, session: Db) -> ProblemDetail:
    return ProblemRepository(session, user).support(problem_id, True)


@router.delete("/problems/{problem_id}/support", response_model=ProblemDetail)
def unsupport_problem(problem_id: str, user: Me, session: Db) -> ProblemDetail:
    return ProblemRepository(session, user).support(problem_id, False)


@router.post("/problems/{problem_id}/fixed", response_model=ProblemDetail)
def mark_fixed(problem_id: str, payload: Fixed, user: Me, session: Db) -> ProblemDetail:
    return ProblemRepository(session, user).fixed(problem_id, payload.fixed)


@router.post("/problems/{problem_id}/comments", response_model=ProblemDetail, status_code=status.HTTP_201_CREATED, dependencies=[Depends(problem_comment_limiter)])
def comment_on_problem(problem_id: str, payload: NewComment, user: Me, session: Db) -> ProblemDetail:
    return ProblemRepository(session, user).comment(problem_id, payload.body)


@router.delete("/problems/{problem_id}/comments/{comment_id}", response_model=ProblemDetail)
def delete_problem_comment(problem_id: str, comment_id: str, user: Me, session: Db) -> ProblemDetail:
    return ProblemRepository(session, user).delete_comment(problem_id, comment_id)


@router.post("/problem-flags/{kind}/{target_id}", status_code=status.HTTP_204_NO_CONTENT, dependencies=[Depends(report_limiter)])
def flag_problem(kind: Literal["problem", "comment"], target_id: str, payload: Flag, user: Me, session: Db) -> None:
    ProblemRepository(session, user).flag(kind, target_id, payload.reason)


@router.get("/admin/problem-flags", response_model=list[Flagged])
def flagged_problems(user: Moderator, session: Db) -> list[Flagged]:
    return ProblemRepository(session, user).flagged()


@router.post("/admin/problem-flags/{kind}/{target_id}", status_code=status.HTTP_204_NO_CONTENT)
def decide_flag(kind: Literal["problem", "comment"], target_id: str, payload: Verdict, user: Moderator, session: Db) -> None:
    ProblemRepository(session, user).decide(kind, target_id, payload.remove)
