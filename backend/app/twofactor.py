"""A second step for staff sign-in: the 6-digit code from an authenticator app.

Off until a staff member turns it on. Recovery codes cover a lost phone, and the
site owner can switch the admin's off with ADMIN_2FA_OFF=true.
"""

import base64
import hashlib
import hmac
import os
import secrets
import struct
import time
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Response, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from .db import get_session
from .models import TwoFactorRecord, UserRecord
from .ratelimit import twofactor_limiter
from .security import get_current_user, password_hash
from .trust import add_audit

router = APIRouter(prefix="/api/v1/auth/2fa")
Db = Annotated[Session, Depends(get_session)]
STEP = 30


def _error(code: int, name: str, message: str) -> HTTPException:
    return HTTPException(status_code=code, detail={"code": name, "message": message})


def totp(secret: str, step: int) -> str:
    """RFC 6238 with SHA-1 and six digits, what authenticator apps expect."""
    digest = hmac.new(base64.b32decode(secret), struct.pack(">Q", step), hashlib.sha1).digest()
    at = digest[-1] & 15
    return f"{(struct.unpack('>I', digest[at:at + 4])[0] & 0x7FFFFFFF) % 1_000_000:06d}"


def _digest(code: str) -> str:
    return hashlib.sha256(code.replace("-", "").strip().lower().encode()).hexdigest()


def _accept(record: TwoFactorRecord, code: str) -> bool:
    """True once for a current app code or an unused recovery code."""
    code = code.strip().replace(" ", "")
    now = int(time.time()) // STEP
    for step in (now - 1, now, now + 1):
        if step > record.last_step and hmac.compare_digest(totp(record.secret, step).encode(), code.encode()):
            record.last_step = step
            return True
    if _digest(code) in record.recovery:
        record.recovery = [h for h in record.recovery if h != _digest(code)]
        return True
    return False


def check_second_step(session: Session, user_id: str, code: str) -> None:
    """Called after the password was right."""
    # Locked so that one code cannot be used by two sign-ins at once.
    record = session.get(TwoFactorRecord, user_id, with_for_update=True)
    if record is None or not record.enabled:
        return
    if not code.strip():
        raise _error(401, "two_factor_needed", "Enter the 6-digit code from your authenticator app.")
    twofactor_limiter.check(user_id)
    if not _accept(record, code):
        raise _error(401, "two_factor_wrong", "That authenticator code is not right. Wait for the next one and try again.")
    session.commit()


def switch_off_for_admin(session: Session) -> None:
    if os.getenv("ADMIN_2FA_OFF", "").lower() != "true":
        return
    admin = session.scalar(select(UserRecord).where(UserRecord.username == "admin"))
    record = session.get(TwoFactorRecord, admin.id) if admin else None
    if record is not None:
        session.delete(record)
        session.commit()


def _staff(user: Annotated[dict, Depends(get_current_user)]) -> dict:
    if set(user["roles"]) == {"citizen"}:
        raise _error(403, "staff_only", "This is for staff accounts.")
    return user


Staff = Annotated[dict, Depends(_staff)]


class Password(BaseModel):
    password: str = Field(max_length=200)


class Code(BaseModel):
    code: str = Field(min_length=6, max_length=20)


class Setup(BaseModel):
    secret: str
    link: str


class Recovery(BaseModel):
    recovery_codes: list[str]


class State(BaseModel):
    enabled: bool


def _check_password(user: dict, password: str) -> None:
    twofactor_limiter.check(user["id"])
    if not password_hash.verify(password, user["password_hash"]):
        raise _error(status.HTTP_403_FORBIDDEN, "wrong_password", "That password is not right.")


@router.get("", response_model=State)
def state(user: Staff, session: Db) -> State:
    record = session.get(TwoFactorRecord, user["id"])
    return State(enabled=bool(record and record.enabled))


@router.post("/setup", response_model=Setup)
def setup(payload: Password, user: Staff, session: Db, response: Response) -> Setup:
    response.headers["Cache-Control"] = "no-store"
    _check_password(user, payload.password)
    record = session.get(TwoFactorRecord, user["id"])
    if record is not None and record.enabled:
        raise _error(409, "already_on", "It is already on.")
    record = record or TwoFactorRecord(user_id=user["id"])
    record.secret = base64.b32encode(secrets.token_bytes(20)).decode()
    record.enabled, record.recovery, record.last_step = False, [], 0
    session.add(record)
    session.commit()
    return Setup(secret=record.secret, link=f"otpauth://totp/Naanjil:{user['username']}?secret={record.secret}&issuer=Naanjil")


@router.post("/enable", response_model=Recovery)
def enable(payload: Code, user: Staff, session: Db, response: Response) -> Recovery:
    response.headers["Cache-Control"] = "no-store"
    twofactor_limiter.check(user["id"])
    record = session.get(TwoFactorRecord, user["id"])
    if record is None or record.enabled or not _accept(record, payload.code):
        raise _error(400, "two_factor_wrong", "That code is not right. Check the time on your phone and try again.")
    # 64 random bits each: too many to guess back from the stored hashes.
    codes = [f"{secrets.token_hex(4)}-{secrets.token_hex(4)}" for _ in range(8)]
    record.enabled, record.recovery = True, [_digest(c) for c in codes]
    add_audit(session, user["id"], "two_factor.on", "user", user["id"])
    session.commit()
    return Recovery(recovery_codes=codes)


@router.post("/disable", response_model=State)
def disable(payload: Code, user: Staff, session: Db) -> State:
    twofactor_limiter.check(user["id"])
    record = session.get(TwoFactorRecord, user["id"])
    if record is None or not record.enabled or not _accept(record, payload.code):
        raise _error(400, "two_factor_wrong", "That code is not right.")
    session.delete(record)
    add_audit(session, user["id"], "two_factor.off", "user", user["id"])
    session.commit()
    return State(enabled=False)
