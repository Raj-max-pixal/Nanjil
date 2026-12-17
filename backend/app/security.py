import hashlib
import os
import secrets
from datetime import UTC, datetime, timedelta
from typing import Annotated
from uuid import uuid4

import jwt
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from pwdlib import PasswordHash
from sqlalchemy import select
from sqlalchemy.orm import Session

from .db import get_session
from .models import RefreshSessionRecord, UserRecord
from .schemas import Badge, UserPublic

password_hash = PasswordHash.recommended()
bearer = HTTPBearer(auto_error=False)
secret = os.getenv("JWT_SECRET", "development-only-change-me")
algorithm = "HS256"

PERMISSIONS = {
    "citizen": {"complaint:create", "profile:self"},
    "official": {
        "complaint:create",
        "complaint:manage",
        "announcement:create",
        "profile:self",
    },
    "platform_admin": {
        "complaint:create",
        "complaint:manage",
        "announcement:create",
        "verification:manage",
        "moderation:manage",
        "user:manage",
        "audit:read",
        "profile:self",
    },
}


def user_dict(record: UserRecord) -> dict:
    return {
        "id": record.id,
        "username": record.username,
        "full_name": record.full_name,
        "password_hash": record.password_hash,
        "roles": list(record.roles),
        "badge": Badge(record.badge),
        "locality": record.locality,
        "is_active": record.is_active,
    }


def public_user(user: dict) -> UserPublic:
    return UserPublic(
        id=user["id"],
        username=user["username"],
        full_name=user["full_name"],
        roles=user["roles"],
        badge=user["badge"],
        locality=user["locality"],
    )


def seed_identity(session: Session) -> None:
    seed_users = [
            UserRecord(
                id="u-admin",
                username="admin",
                full_name="Arun S.",
                password_hash=password_hash.hash("Admin@123"),
                roles=["platform_admin"],
                badge=Badge.official.value,
                locality="Nagercoil",
            ),
            UserRecord(
                id="u-maria",
                username="maria",
                full_name="Maria Selvi",
                password_hash=password_hash.hash("Citizen@123"),
                roles=["citizen"],
                badge=Badge.citizen.value,
                locality="Nagercoil",
            ),
            UserRecord(
                id="u-official",
                username="kk_updates",
                full_name="Kanyakumari District Updates",
                password_hash=password_hash.hash(secrets.token_urlsafe(32)),
                roles=["official"],
                badge=Badge.official.value,
                locality="Kanyakumari",
            ),
            UserRecord(
                id="u-arun",
                username="arun_civic",
                full_name="Arun Kumar",
                password_hash=password_hash.hash(secrets.token_urlsafe(32)),
                roles=["citizen"],
                badge=Badge.civic_reporter.value,
                locality="Suchindram",
            ),
        ]
    changed = False
    for user in seed_users:
        if session.get(UserRecord, user.id) is None:
            session.add(user)
            changed = True
    if changed:
        session.commit()


def secure_accounts(session: Session) -> None:
    """Make production safe regardless of what an older database contains.

    * ADMIN_PASSWORD (env) creates or resets the ``admin`` account's password, so the
      published demo password stops working as soon as it is set.
    * Without SEED_DEMO_DATA=true, the demo citizen account is given an unknown password.
    """
    changed = False
    admin_password = os.getenv("ADMIN_PASSWORD", "")
    if admin_password:
        if len(admin_password) < 12:
            raise RuntimeError("ADMIN_PASSWORD must be at least 12 characters.")
        admin = session.scalar(select(UserRecord).where(UserRecord.username == "admin"))
        if admin is None:
            admin = UserRecord(
                id="u-admin", username="admin", full_name="Platform Administrator",
                password_hash="", roles=["platform_admin"], badge=Badge.official.value,
                locality="Nagercoil",
            )
            session.add(admin)
        if not password_hash.verify(admin_password, admin.password_hash or password_hash.hash("x")):
            admin.password_hash = password_hash.hash(admin_password)
            admin.is_active = True
            changed = True
        if admin.password_hash == "":
            admin.password_hash = password_hash.hash(admin_password)
            changed = True
    if os.getenv("SEED_DEMO_DATA", "true").lower() != "true":
        maria = session.scalar(select(UserRecord).where(UserRecord.username == "maria"))
        if maria and password_hash.verify("Citizen@123", maria.password_hash):
            maria.password_hash = password_hash.hash(secrets.token_urlsafe(32))
            changed = True
    if changed:
        session.commit()


def authenticate(session: Session, username: str, password: str) -> dict | None:
    record = session.scalar(
        select(UserRecord).where(UserRecord.username == username.lower())
    )
    if (
        not record
        or not record.is_active
        or not password_hash.verify(password, record.password_hash)
    ):
        return None
    return user_dict(record)


def register(
    session: Session,
    username: str,
    full_name: str,
    password: str,
    locality: str,
) -> dict:
    key = username.lower()
    existing = session.scalar(
        select(UserRecord.id).where(UserRecord.username == key)
    )
    if existing:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail={
                "code": "username_taken",
                "message": "That username is already in use.",
            },
        )
    record = UserRecord(
        id=str(uuid4()),
        username=key,
        full_name=full_name,
        password_hash=password_hash.hash(password),
        roles=["citizen"],
        badge=Badge.citizen.value,
        locality=locality,
    )
    session.add(record)
    session.commit()
    return user_dict(record)


def issue_tokens(session: Session, user: dict) -> tuple[str, str, int]:
    now = datetime.now(UTC)
    expires_in = 15 * 60
    access = jwt.encode(
        {
            "sub": user["id"],
            "username": user["username"],
            "roles": user["roles"],
            "iat": now,
            "exp": now + timedelta(seconds=expires_in),
            "type": "access",
        },
        secret,
        algorithm=algorithm,
    )
    refresh = secrets.token_urlsafe(48)
    session.add(
        RefreshSessionRecord(
            token_hash=hashlib.sha256(refresh.encode()).hexdigest(),
            user_id=user["id"],
            expires_at=now + timedelta(days=30),
        )
    )
    session.commit()
    return access, refresh, expires_in


def rotate_refresh(
    session: Session, raw_token: str
) -> tuple[dict, str, str, int]:
    key = hashlib.sha256(raw_token.encode()).hexdigest()
    refresh_session = session.get(RefreshSessionRecord, key)
    expires_at = refresh_session.expires_at if refresh_session else None
    if expires_at and expires_at.tzinfo is None:
        expires_at = expires_at.replace(tzinfo=UTC)
    if (
        not refresh_session
        or refresh_session.revoked
        or expires_at is None
        or expires_at <= datetime.now(UTC)
    ):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail={
                "code": "invalid_refresh",
                "message": "Refresh session is invalid or expired.",
            },
        )
    refresh_session.revoked = True
    record = session.get(UserRecord, refresh_session.user_id)
    if not record or not record.is_active:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail={
                "code": "inactive_user",
                "message": "Account is unavailable.",
            },
        )
    session.commit()
    user = user_dict(record)
    access, refresh, expires_in = issue_tokens(session, user)
    return user, access, refresh, expires_in


def get_current_user(
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer)],
    session: Annotated[Session, Depends(get_session)],
) -> dict:
    if not credentials:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail={
                "code": "authentication_required",
                "message": "Sign in to continue.",
            },
        )
    try:
        payload = jwt.decode(
            credentials.credentials, secret, algorithms=[algorithm]
        )
        if payload.get("type") != "access":
            raise ValueError("wrong token type")
    except (jwt.PyJWTError, ValueError):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail={
                "code": "invalid_token",
                "message": "Access token is invalid or expired.",
            },
        ) from None
    record = session.get(UserRecord, payload.get("sub"))
    if not record or not record.is_active:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail={
                "code": "inactive_user",
                "message": "Account is unavailable.",
            },
        )
    return user_dict(record)


def get_optional_user(
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer)],
    session: Annotated[Session, Depends(get_session)],
) -> dict | None:
    """Return the signed-in viewer while keeping public feeds accessible."""
    if not credentials:
        return None
    return get_current_user(credentials, session)


def require_permission(permission: str):
    def dependency(user: Annotated[dict, Depends(get_current_user)]) -> dict:
        granted = set().union(
            *(PERMISSIONS.get(role, set()) for role in user["roles"])
        )
        if permission not in granted:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail={
                    "code": "permission_denied",
                    "message": "Your account cannot perform this action.",
                },
            )
        return user

    return dependency
