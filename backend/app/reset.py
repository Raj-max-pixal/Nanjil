"""Forgot password, without an email service.

The person asks the administrator, who checks who they are and gives them a code.
The code works once, for 30 minutes, and dies after five wrong tries. Staff
accounts can't be reset this way.
"""

import hashlib
import secrets
from datetime import UTC, datetime, timedelta
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy import select, update
from sqlalchemy.orm import Session

from .db import get_session
from .models import PasswordResetRecord, RefreshSessionRecord, UserRecord
from .ratelimit import reset_limiter
from .security import password_hash, require_permission
from .trust import add_audit

router = APIRouter(prefix="/api/v1")
Db = Annotated[Session, Depends(get_session)]
Manager = Annotated[dict, Depends(require_permission("user:manage"))]

# No 0/O or 1/I, so a code read out over the phone is not mistaken.
LETTERS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
MINUTES = 30
TRIES = 5


class CodeRequest(BaseModel):
    username: str = Field(min_length=3, max_length=30)


class Code(BaseModel):
    username: str
    full_name: str
    code: str
    minutes: int


class Reset(BaseModel):
    username: str = Field(min_length=3, max_length=30)
    code: str = Field(min_length=8, max_length=12)
    new_password: str = Field(min_length=10, max_length=128)


def _error(code: int, name: str, message: str) -> HTTPException:
    return HTTPException(status_code=code, detail={"code": name, "message": message})


def _digest(code: str) -> str:
    return hashlib.sha256(code.replace("-", "").replace(" ", "").upper().encode()).hexdigest()


def _person(session: Session, username: str) -> UserRecord | None:
    return session.scalar(select(UserRecord).where(UserRecord.username == username.strip().lstrip("@").lower()))


@router.post("/admin/password-codes", response_model=Code, status_code=status.HTTP_201_CREATED)
def make_code(payload: CodeRequest, admin: Manager, session: Db) -> Code:
    person = _person(session, payload.username)
    if person is None or not person.is_active:
        raise _error(404, "user_not_found", "No account has that username.")
    if set(person.roles) != {"citizen"}:
        raise _error(403, "staff_account", "Staff passwords can't be reset this way.")
    code = "".join(secrets.choice(LETTERS) for _ in range(8))
    record = session.get(PasswordResetRecord, person.id) or PasswordResetRecord(user_id=person.id)
    record.code_hash, record.tries = _digest(code), 0
    record.expires_at = datetime.now(UTC) + timedelta(minutes=MINUTES)
    session.add(record)
    add_audit(session, admin["id"], "password.code_made", "user", person.id)
    session.commit()
    return Code(username=person.username, full_name=person.full_name, code=f"{code[:4]}-{code[4:]}", minutes=MINUTES)


@router.post("/auth/reset-password", status_code=status.HTTP_204_NO_CONTENT, dependencies=[Depends(reset_limiter)])
def reset_password(payload: Reset, session: Db) -> None:
    # One message for every failure, so it does not tell which usernames exist.
    wrong = _error(400, "wrong_code", "That username and code don't match, or the code has expired.")
    person = _person(session, payload.username)
    if person is None or not person.is_active or set(person.roles) != {"citizen"}:
        raise wrong
    # Count the try in the database itself, so guesses sent together can't share one.
    counted = session.execute(update(PasswordResetRecord).where(PasswordResetRecord.user_id == person.id, PasswordResetRecord.tries < TRIES)
                              .values(tries=PasswordResetRecord.tries + 1))
    session.commit()
    record = session.get(PasswordResetRecord, person.id)
    if counted.rowcount != 1 or record is None:
        raise wrong
    expires = record.expires_at if record.expires_at.tzinfo else record.expires_at.replace(tzinfo=UTC)
    if expires <= datetime.now(UTC) or not secrets.compare_digest(record.code_hash, _digest(payload.code)):
        raise wrong
    person.password_hash = password_hash.hash(payload.new_password)
    session.delete(record)
    session.execute(update(RefreshSessionRecord).where(RefreshSessionRecord.user_id == person.id).values(revoked=True))
    add_audit(session, person.id, "password.reset", "user", person.id)
    session.commit()
