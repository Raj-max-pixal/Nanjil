"""Alerts for one person: kept in the app, and pushed to browsers that agreed.

The push key pair is made by the server the first time it is needed and kept in
the database, so nobody has to copy a secret. Messages carry no phone numbers,
because they can show on a locked screen.
"""

import base64
import json
import logging
from concurrent.futures import ThreadPoolExecutor
from datetime import UTC, datetime, timedelta
from typing import Annotated, Literal
from urllib.parse import urlsplit
from uuid import uuid4

from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives.serialization import Encoding, PublicFormat
from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field, field_validator
from pywebpush import WebPushException, webpush
from sqlalchemy import String, cast, delete, func, or_, select, update
from sqlalchemy.orm import Session, sessionmaker

from .db import get_session
from .models import AlertRecord, AppKeyRecord, PushSubscriptionRecord, UserRecord
from .ratelimit import push_limiter
from .security import PERMISSIONS, get_current_user

log = logging.getLogger("uvicorn.error")
router = APIRouter(prefix="/api/v1")
Me = Annotated[dict, Depends(get_current_user)]
Db = Annotated[Session, Depends(get_session)]

SITE = "https://namma-kumari-web-2kf8.onrender.com"
KEEP_DAYS = 60
MAX_BROWSERS = 10
# Addresses come from browsers, so only real push services are ever called.
PUSH_HOSTS = ("fcm.googleapis.com", "updates.push.services.mozilla.com", "web.push.apple.com")
PUSH_SUFFIXES = (".push.apple.com", ".notify.windows.com", ".push.services.mozilla.com")

# code: (page to open, English title, English text, Tamil title, Tamil text)
WORDS: dict[str, tuple[str, str, str, str, str]] = {
    "new_booking": ("desk", "New booking", "{what}, {when}. {place}", "புதிய முன்பதிவு", "{what}, {when}. {place}"),
    "new_order": ("desk", "New order", "{what}, to collect {when}. {place}", "புதிய ஆர்டர்", "{what}, வாங்கும் நேரம் {when}. {place}"),
    "confirmed": ("bookings", "Confirmed", "{place} confirmed: {what}, {when}", "உறுதியானது", "{place}: {what}, {when}"),
    "ready": ("bookings", "Ready to collect", "Your order from {place} is ready.", "ஆர்டர் தயார்", "{place} ஆர்டர் வாங்கத் தயார்."),
    "declined": ("bookings", "Not accepted", "{place} could not accept {what}, {when}. {reason}", "ஏற்கப்படவில்லை", "{place}: {what}, {when}. {reason}"),
    "cancelled_by_place": ("bookings", "Cancelled", "{place} cancelled {what}, {when}. {reason}", "ரத்தானது", "{place} ரத்து செய்தது: {what}, {when}. {reason}"),
    "cancelled_by_customer": ("desk", "Customer cancelled", "{what}, {when}. {place}", "வாடிக்கையாளர் ரத்து செய்தார்", "{what}, {when}. {place}"),
    "place_approved": ("desk", "You are live", "{place} is approved. People can see it now.", "வெளியானது", "{place} ஏற்கப்பட்டது. இப்போது மக்கள் பார்க்கலாம்."),
    "place_rejected": ("desk", "Not approved", "{place}: {reason}", "ஏற்கப்படவில்லை", "{place}: {reason}"),
    "claim_approved": ("desk", "You are the owner now", "Add your prices and hours for {place}.", "இப்போது நீங்கள் உரிமையாளர்", "{place}-க்கு விலை, நேரம் சேர்க்கவும்."),
    "claim_rejected": ("desk", "Request not approved", "{place}: {reason}", "கோரிக்கை ஏற்கப்படவில்லை", "{place}: {reason}"),
    "check_waiting": ("review", "Something to check", "{place} is waiting in Review shops.", "சரிபார்க்க வேண்டும்", "{place} ஆய்வுக்குக் காத்திருக்கிறது."),
    "problem_comment": ("problem-{id}", "New comment", "On the problem you posted: {what}", "புதிய கருத்து", "நீங்கள் பதிவிட்ட பிரச்சனையில்: {what}"),
    "problem_fixed": ("problem-{id}", "Marked as fixed", "{what}. Is it fixed for you too?", "சரியானதாகக் குறிக்கப்பட்டது", "{what}. உங்களுக்கும் சரியாகிவிட்டதா?"),
    "problem_reopened": ("problem-{id}", "Problem is back", "{what}", "பிரச்சனை மீண்டும் உள்ளது", "{what}"),
    "problem_removed": ("problem-mine", "Post removed", "A moderator removed: {what}", "பதிவு நீக்கப்பட்டது", "மதிப்பாய்வாளர் நீக்கினார்: {what}"),
    "problem_flagged": ("problem-review", "Something to check", "People reported: {what}", "சரிபார்க்க வேண்டும்", "மக்கள் புகார் செய்தது: {what}"),
    "event_waiting": ("event-review", "Something to check", "{what} is waiting in Review events.", "சரிபார்க்க வேண்டும்", "{what} ஆய்வுக்குக் காத்திருக்கிறது."),
    "event_approved": ("event-{id}", "Your event is live", "{what}. Share it so people come.", "உங்கள் நிகழ்ச்சி வெளியானது", "{what}. அனைவரும் வரப் பகிருங்கள்."),
    "event_rejected": ("event-mine", "Event not approved", "{what}: {reason}", "நிகழ்ச்சி ஏற்கப்படவில்லை", "{what}: {reason}"),
    "event_cancelled": ("event-{id}", "Event cancelled", "{what}", "நிகழ்ச்சி ரத்தானது", "{what}"),
    "blood_needed": ("board-{id}", "Blood needed", "{what}. Can you give?", "இரத்தம் தேவை", "{what}. நீங்கள் கொடுக்க முடியுமா?"),
    "blood_check": ("board-{id}", "New blood request", "Please check it looks real: {what}", "புதிய இரத்தக் கோரிக்கை", "உண்மையானதா எனப் பார்க்கவும்: {what}"),
    "blood_offer": ("board-{id}", "Someone can give blood", "{what}. Open it to call them.", "ஒருவர் இரத்தம் கொடுக்கத் தயார்", "{what}. அழைக்கத் திறக்கவும்."),
    "blood_done": ("board-{id}", "No longer needed", "{what}. Thank you for offering.", "இனி தேவையில்லை", "{what}. முன்வந்ததற்கு நன்றி."),
    "board_reply": ("board-{id}", "Someone answered you", "{what}. Open it to read.", "உங்களுக்குப் பதில் வந்துள்ளது", "{what}. படிக்கத் திறக்கவும்."),
    "board_done": ("board-{id}", "Closed", "{what}. Thank you for helping.", "முடிந்தது", "{what}. உதவியதற்கு நன்றி."),
    "board_removed": ("board-mine", "Post removed", "A moderator removed: {what}", "பதிவு நீக்கப்பட்டது", "மதிப்பாய்வாளர் நீக்கினார்: {what}"),
    "board_flagged": ("board-review", "Something to check", "People reported: {what}", "சரிபார்க்க வேண்டும்", "மக்கள் புகார் செய்தது: {what}"),
    "food_offered": ("charity", "Food to collect", "Function food for {what}. Open to accept.", "உணவு உள்ளது", "{what} பேருக்கான விழா உணவு. ஏற்கத் திறக்கவும்."),
    "food_taken": ("charity", "A charity is coming", "{what} accepted your food.", "அறக்கட்டளை வருகிறது", "{what} உங்கள் உணவை ஏற்றது."),
    "food_released": ("charity", "Pickup dropped", "{what} cannot come. Others can still accept it.", "வர இயலவில்லை", "{what} வர இயலவில்லை. மற்றவர்கள் ஏற்கலாம்."),
    "food_cancelled": ("charity", "Food withdrawn", "{what}. No need to go.", "உணவு ரத்து", "{what}. செல்ல வேண்டாம்."),
    "charity_waiting": ("charity-review", "Something to check", "{what} wants to collect food.", "சரிபார்க்க வேண்டும்", "{what} உணவு பெற விரும்புகிறது."),
    "charity_approved": ("charity", "You are approved", "{what} will now hear about leftover food.", "ஏற்கப்பட்டது", "{what} இனி உணவு அறிவிப்புகளைப் பெறும்."),
    "charity_rejected": ("charity", "Not approved", "{what} was not approved.", "ஏற்கப்படவில்லை", "{what} ஏற்கப்படவில்லை."),
    "test": ("alerts", "Alerts are on", "You will hear about your bookings and orders here.", "அறிவிப்புகள் இயங்குகின்றன", "உங்கள் முன்பதிவு, ஆர்டர் செய்திகள் இங்கே வரும்."),
}

_pool = ThreadPoolExecutor(max_workers=2, thread_name_prefix="push")


class Alert(BaseModel):
    id: str
    title: str
    body: str
    go: str
    read: bool
    created_at: datetime


class Alerts(BaseModel):
    unread: int
    items: list[Alert]


class Subscription(BaseModel):
    endpoint: str = Field(max_length=600)
    p256dh: str = Field(min_length=20, max_length=120, pattern=r"^[A-Za-z0-9_\-=]+$")
    auth: str = Field(min_length=10, max_length=60, pattern=r"^[A-Za-z0-9_\-=]+$")
    language: Literal["en", "ta"] = "en"

    @field_validator("endpoint")
    @classmethod
    def _known(cls, value: str) -> str:
        url = urlsplit(value)
        host = url.hostname or ""
        if url.scheme != "https" or url.port not in (None, 443) or url.username or not (host in PUSH_HOSTS or host.endswith(PUSH_SUFFIXES)):
            raise ValueError("This browser's alert service is not supported.")
        return value


class Browser(BaseModel):
    endpoint: str = Field(max_length=600)


def words(code: str, data: dict, language: str) -> tuple[str, str, str]:
    go, *texts = WORDS[code]
    title, body = texts[2:] if language == "ta" else texts[:2]
    filled = body.format_map({"what": "", "when": "", "place": "", "reason": "", **data})
    return title, " ".join(filled.split()), go.format_map({"id": "", **data})


def _b64(raw: bytes) -> str:
    return base64.urlsafe_b64encode(raw).rstrip(b"=").decode()


def _private(session: Session) -> str:
    record = session.get(AppKeyRecord, "push")
    if record is None:
        secret = ec.generate_private_key(ec.SECP256R1()).private_numbers().private_value
        record = AppKeyRecord(name="push", value=_b64(secret.to_bytes(32, "big")))
        session.add(record)
        session.commit()
    return record.value


def public_key(session: Session) -> str:
    raw = base64.urlsafe_b64decode(_private(session) + "=")
    key = ec.derive_private_key(int.from_bytes(raw, "big"), ec.SECP256R1())
    return _b64(key.public_key().public_bytes(Encoding.X962, PublicFormat.UncompressedPoint))


def _send(factory: sessionmaker, private: str, messages: list[tuple[dict, str]]) -> None:
    gone = []
    for browser, text in messages:
        try:
            webpush(browser, text, vapid_private_key=private, vapid_claims={"sub": SITE}, ttl=24 * 3600, timeout=10)
        except WebPushException as error:
            code = getattr(error.response, "status_code", None)
            if code in (404, 410):
                gone.append(browser["endpoint"])
            else:
                log.warning("Push failed with status %s", code)
        except Exception as error:
            log.warning("Push failed: %s", type(error).__name__)
    if gone:
        with factory() as session:
            session.execute(delete(PushSubscriptionRecord).where(PushSubscriptionRecord.endpoint.in_(gone)))
            session.commit()


def notify(session: Session, user_ids: list[str | None], code: str, **data: str) -> None:
    """Call after the change itself is saved. A problem here never undoes it."""
    try:
        people = {u for u in user_ids if u}
        if not people:
            return
        for user_id in people:
            session.add(AlertRecord(id=str(uuid4()), user_id=user_id, code=code, data=data))
        session.commit()
        browsers = session.scalars(select(PushSubscriptionRecord).where(PushSubscriptionRecord.user_id.in_(people))).all()
        if not browsers:
            return
        messages = []
        for b in browsers:
            title, body, go = words(code, data, b.language)
            messages.append(({"endpoint": b.endpoint, "keys": {"p256dh": b.p256dh, "auth": b.auth}},
                             json.dumps({"title": title, "body": body, "go": go})))
        _pool.submit(_send, sessionmaker(session.get_bind()), _private(session), messages)
    except Exception as error:
        session.rollback()
        log.warning("Alert %s failed: %s", code, type(error).__name__)


def moderators(session: Session) -> list[str]:
    roles = cast(UserRecord.roles, String)
    able = [role for role, can in PERMISSIONS.items() if "moderation:manage" in can]
    return list(session.scalars(select(UserRecord.id).where(or_(*(roles.contains(f'"{role}"') for role in able))).limit(20)))


@router.get("/alerts", response_model=Alerts)
def my_alerts(user: Me, session: Db, language: Literal["en", "ta"] = "en") -> Alerts:
    session.execute(delete(AlertRecord).where(
        AlertRecord.user_id == user["id"], AlertRecord.created_at < datetime.now(UTC) - timedelta(days=KEEP_DAYS)))
    session.commit()
    rows = session.scalars(select(AlertRecord).where(AlertRecord.user_id == user["id"])
                           .order_by(AlertRecord.created_at.desc()).limit(50)).all()
    unread = session.scalar(select(func.count()).select_from(AlertRecord).where(
        AlertRecord.user_id == user["id"], AlertRecord.read.is_(False)))
    items = []
    for r in rows:
        if r.code in WORDS:
            title, body, go = words(r.code, r.data, language)
            items.append(Alert(id=r.id, title=title, body=body, go=go, read=r.read, created_at=r.created_at))
    return Alerts(unread=unread, items=items)


@router.post("/alerts/read", status_code=status.HTTP_204_NO_CONTENT)
def read_alerts(user: Me, session: Db) -> None:
    session.execute(update(AlertRecord).where(AlertRecord.user_id == user["id"], AlertRecord.read.is_(False)).values(read=True))
    session.commit()


@router.get("/push/key")
def push_key(session: Db) -> dict[str, str]:
    return {"key": public_key(session)}


@router.post("/push/subscriptions", status_code=status.HTTP_204_NO_CONTENT, dependencies=[Depends(push_limiter)])
def subscribe(payload: Subscription, user: Me, session: Db) -> None:
    mine = session.scalars(select(PushSubscriptionRecord).where(PushSubscriptionRecord.user_id == user["id"])
                           .order_by(PushSubscriptionRecord.created_at)).all()
    known = session.get(PushSubscriptionRecord, payload.endpoint)
    if known is None and len(mine) >= MAX_BROWSERS:
        session.delete(mine[0])
    # A shared browser belongs to whoever signed in last.
    session.merge(PushSubscriptionRecord(endpoint=payload.endpoint, user_id=user["id"], p256dh=payload.p256dh,
                                         auth=payload.auth, language=payload.language, created_at=datetime.now(UTC)))
    session.commit()


@router.post("/push/unsubscribe", status_code=status.HTTP_204_NO_CONTENT)
def unsubscribe(payload: Browser, user: Me, session: Db) -> None:
    session.execute(delete(PushSubscriptionRecord).where(
        PushSubscriptionRecord.endpoint == payload.endpoint, PushSubscriptionRecord.user_id == user["id"]))
    session.commit()


@router.post("/push/test", status_code=status.HTTP_204_NO_CONTENT, dependencies=[Depends(push_limiter)])
def test_push(user: Me, session: Db) -> None:
    if not session.scalar(select(func.count()).select_from(PushSubscriptionRecord).where(PushSubscriptionRecord.user_id == user["id"])):
        raise HTTPException(status_code=409, detail={"code": "no_browser", "message": "Turn on alerts in this browser first."})
    notify(session, [user["id"]], "test")
