"""Sign in with Google, Facebook, GitHub, LinkedIn or Microsoft.

A provider is offered only when its <NAME>_CLIENT_ID and <NAME>_CLIENT_SECRET
are set. The provider's own tokens are used once to read the account id and
name, and are never stored. The app receives a one-time code that works only
with a secret it created before leaving, so a stolen link cannot be used.
"""

import base64
import hashlib
import hmac
import os
import re
import secrets
from datetime import UTC, datetime, timedelta
from urllib.parse import urlencode
from uuid import uuid4

import httpx
import jwt
from fastapi import APIRouter, Depends, Request
from fastapi.responses import RedirectResponse
from pydantic import BaseModel, Field
from sqlalchemy import delete, select
from sqlalchemy.orm import Session
from typing import Annotated

from . import security
from .db import get_session
from .models import IdentityRecord, LoginCodeRecord, UserRecord, TwoFactorRecord
from .ratelimit import login_limiter
from .schemas import Badge, TokenPair

PROVIDERS = {
    "google": {
        "authorize": "https://accounts.google.com/o/oauth2/v2/auth",
        "token": "https://oauth2.googleapis.com/token",
        "user": "https://openidconnect.googleapis.com/v1/userinfo",
        "scope": "openid profile", "id": "sub", "pkce": True,
    },
    "facebook": {
        "authorize": "https://www.facebook.com/v23.0/dialog/oauth",
        "token": "https://graph.facebook.com/v23.0/oauth/access_token",
        "user": "https://graph.facebook.com/v23.0/me?fields=id,name",
        "scope": "public_profile", "id": "id", "pkce": False,
    },
    "github": {
        "authorize": "https://github.com/login/oauth/authorize",
        "token": "https://github.com/login/oauth/access_token",
        "user": "https://api.github.com/user",
        "scope": "", "id": "id", "pkce": False,
    },
    "linkedin": {
        "authorize": "https://www.linkedin.com/oauth/v2/authorization",
        "token": "https://www.linkedin.com/oauth/v2/accessToken",
        "user": "https://api.linkedin.com/v2/userinfo",
        "scope": "openid profile", "id": "sub", "pkce": False,
    },
    "microsoft": {
        "authorize": "https://login.microsoftonline.com/common/oauth2/v2.0/authorize",
        "token": "https://login.microsoftonline.com/common/oauth2/v2.0/token",
        "user": "https://graph.microsoft.com/oidc/userinfo",
        "scope": "openid profile", "id": "sub", "pkce": True,
    },
}
WEB_ORIGINS = ("https://namma-kumari-web-2kf8.onrender.com", "https://nanjil.earth", "https://www.nanjil.earth")
# The Android app. The one-time code is useless without the secret kept inside the app.
APP_LINK = "naanjil://signin"
COOKIE = "nk_oauth"
router = APIRouter(prefix="/api/v1/auth")


def _keys(provider: str) -> tuple[str, str] | None:
    if provider not in PROVIDERS:
        return None
    pair = tuple(os.getenv(f"{provider.upper()}_CLIENT_{part}", "").strip() for part in ("ID", "SECRET"))
    return pair if all(pair) else None  # type: ignore[return-value]


def _api_url() -> str:
    # Render sets RENDER_EXTERNAL_URL by itself.
    return (os.getenv("PUBLIC_API_URL") or os.getenv("RENDER_EXTERNAL_URL") or "http://localhost:8000").rstrip("/")


def _challenge(verifier: str) -> str:
    return base64.urlsafe_b64encode(hashlib.sha256(verifier.encode()).digest()).rstrip(b"=").decode()


def _hash(value: str) -> str:
    return hashlib.sha256(value.encode()).hexdigest()


def _back(web: str, **params: str) -> RedirectResponse:
    response = RedirectResponse(f"{web}/?{urlencode(params)}", status_code=303)
    response.delete_cookie(COOKIE, path="/api/v1/auth")
    response.headers["Cache-Control"] = "no-store"
    response.headers["Referrer-Policy"] = "no-referrer"
    return response


@router.get("/providers")
def providers() -> list[str]:
    return [name for name in PROVIDERS if _keys(name)]


@router.get("/oauth/{provider}/start", dependencies=[Depends(login_limiter)])
def start(provider: str, challenge: str, web: str = WEB_ORIGINS[0]) -> RedirectResponse:
    if web != APP_LINK and web not in WEB_ORIGINS:
        web = WEB_ORIGINS[0]
    keys = _keys(provider)
    if keys is None or not re.fullmatch(r"[A-Za-z0-9_-]{43}", challenge):
        return _back(web, login_error="unavailable")
    config, nonce, verifier = PROVIDERS[provider], secrets.token_urlsafe(24), secrets.token_urlsafe(48)
    query = {"client_id": keys[0], "redirect_uri": f"{_api_url()}/api/v1/auth/oauth/{provider}/callback",
             "response_type": "code", "state": nonce}
    if config["scope"]:
        query["scope"] = config["scope"]
    if config["pkce"]:
        query |= {"code_challenge": _challenge(verifier), "code_challenge_method": "S256"}
    if provider in ("google", "microsoft"):
        query["prompt"] = "select_account"
    memory = jwt.encode({"type": "oauth", "nonce": nonce, "provider": provider, "challenge": challenge,
                         "web": web, "verifier": verifier, "exp": datetime.now(UTC) + timedelta(minutes=10)},
                        security.secret, algorithm=security.algorithm)
    response = RedirectResponse(f"{config['authorize']}?{urlencode(query)}", status_code=303)
    response.set_cookie(COOKIE, memory, max_age=600, path="/api/v1/auth", httponly=True, samesite="lax",
                        secure=_api_url().startswith("https://"))
    response.headers["Cache-Control"] = "no-store"
    return response


def read_account(provider: str, code: str, verifier: str) -> tuple[str, str]:
    """Trade the provider's code for the account id and display name."""
    config, keys = PROVIDERS[provider], _keys(provider)
    assert keys is not None
    form = {"client_id": keys[0], "client_secret": keys[1], "code": code, "grant_type": "authorization_code",
            "redirect_uri": f"{_api_url()}/api/v1/auth/oauth/{provider}/callback"}
    if config["pkce"]:
        form["code_verifier"] = verifier
    with httpx.Client(timeout=15, headers={"Accept": "application/json", "User-Agent": "NammaKumari"}) as http:
        token = http.post(config["token"], data=form)
        token.raise_for_status()
        profile = http.get(config["user"], headers={"Authorization": f"Bearer {token.json()['access_token']}"})
        profile.raise_for_status()
    data = profile.json()
    subject = str(data.get(config["id"]) or "")
    if not subject:
        raise ValueError("no_account_id")
    return subject, str(data.get("name") or data.get("login") or "").strip()


def find_or_create(session: Session, provider: str, subject: str, name: str) -> UserRecord:
    # Accounts are matched only by the provider's own id. Matching by email
    # would let someone take over an account they do not own.
    identity = session.get(IdentityRecord, (provider, subject))
    if identity is not None:
        return session.get(UserRecord, identity.user_id)
    base = re.sub(r"[^a-z0-9]+", "_", name.lower()).strip("_")[:22] or provider
    if len(base) < 3:
        base = f"{provider}_{base}"
    while True:
        username = f"{base}_{secrets.randbelow(9000) + 1000}"
        if session.scalar(select(UserRecord.id).where(UserRecord.username == username)) is None:
            break
    user = UserRecord(
        id=str(uuid4()), username=username, full_name=(name if len(name) > 1 else "Kumari friend")[:100],
        password_hash=security.password_hash.hash(secrets.token_urlsafe(48)),
        roles=["citizen"], badge=Badge.citizen.value, locality="Nagercoil")
    session.add(user)
    session.flush()
    session.add(IdentityRecord(provider=provider, subject=subject, user_id=user.id))
    session.commit()
    return user


@router.get("/oauth/{provider}/callback", dependencies=[Depends(login_limiter)])
def callback(provider: str, request: Request, session: Annotated[Session, Depends(get_session)],
             code: str = "", state: str = "") -> RedirectResponse:
    try:
        memory = jwt.decode(request.cookies.get(COOKIE, ""), security.secret, algorithms=[security.algorithm])
        if memory.get("type") != "oauth" or memory["provider"] != provider or not hmac.compare_digest(memory["nonce"], state):
            raise ValueError
    except (jwt.PyJWTError, ValueError, KeyError):
        return _back(WEB_ORIGINS[0], login_error="expired")
    web = memory["web"]
    if not code:
        return _back(web, login_error="cancelled")
    try:
        subject, name = read_account(provider, code, memory["verifier"])
    except (httpx.HTTPError, ValueError, KeyError, AssertionError):
        return _back(web, login_error="failed")
    user = find_or_create(session, provider, subject, name)
    if not user.is_active:
        return _back(web, login_error="blocked")
    now, ticket = datetime.now(UTC), secrets.token_urlsafe(32)
    session.execute(delete(LoginCodeRecord).where(LoginCodeRecord.expires_at < now))
    session.add(LoginCodeRecord(code_hash=_hash(ticket), user_id=user.id, challenge=memory["challenge"],
                                expires_at=now + timedelta(minutes=3)))
    session.commit()
    return _back(web, login_code=ticket)


class Exchange(BaseModel):
    code: str = Field(min_length=20, max_length=100)
    verifier: str = Field(min_length=40, max_length=128)


@router.post("/oauth/exchange", response_model=TokenPair, dependencies=[Depends(login_limiter)])
def exchange(payload: Exchange, session: Annotated[Session, Depends(get_session)]) -> TokenPair:
    record = session.get(LoginCodeRecord, _hash(payload.code))
    user = None
    if record is not None:
        user_id, challenge, expires = record.user_id, record.challenge, record.expires_at
        session.delete(record)  # one use, right or wrong
        session.commit()
        if expires.tzinfo is None:
            expires = expires.replace(tzinfo=UTC)
        if expires > datetime.now(UTC) and hmac.compare_digest(challenge, _challenge(payload.verifier)):
            user = session.get(UserRecord, user_id)
    if user is None or not user.is_active:
        raise security.HTTPException(status_code=401, detail={
            "code": "invalid_login_code", "message": "That sign-in has expired. Please try again."})
    second = session.get(TwoFactorRecord, user.id)
    if second is not None and second.enabled:  # social sign-in must not skip the code
        raise security.HTTPException(status_code=401, detail={
            "code": "two_factor_needed", "message": "Sign in with your password and authenticator code."})
    data = security.user_dict(user)
    access, refresh, expires_in = security.issue_tokens(session, data)
    return TokenPair(access_token=access, refresh_token=refresh, expires_in=expires_in, user=security.public_user(data))
