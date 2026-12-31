"""Alerts for one person: kept in the app, pushed to browsers that agreed, and
fetched by the Android app, which looks for new ones even when it is closed.

The push key pair is made by the server the first time it is needed and kept in
the database, so nobody has to copy a secret. Messages carry no phone numbers,
because they can show on a locked screen.
"""

import base64
import hashlib
import json
import logging
import secrets
from concurrent.futures import ThreadPoolExecutor
from datetime import UTC, datetime, timedelta
from typing import Annotated, Literal
from urllib.parse import urlsplit
from uuid import uuid4

from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives.serialization import Encoding, PublicFormat
from fastapi import APIRouter, Depends, Header, HTTPException, status
from pydantic import BaseModel, Field, field_validator
from pywebpush import WebPushException, webpush
from sqlalchemy import String, cast, delete, func, or_, select, update
from sqlalchemy.orm import Session, sessionmaker

from .db import get_session
from .models import AlertRecord, AnnouncementRecord, AppKeyRecord, PhoneRecord, PushSubscriptionRecord, UserRecord
from .ratelimit import phone_limiter, push_limiter
from .security import PERMISSIONS, get_current_user, get_optional_user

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
    "message": ("chat-{id}", "New message", "{what} sent you a message.", "புதிய செய்தி", "{what} உங்களுக்குச் செய்தி அனுப்பினார்."),
    "follow": ("person-{id}", "New follower", "{what} follows you now.", "புதிய பின்தொடர்பவர்", "{what} உங்களைப் பின்தொடர்கிறார்."),
    "job_new": ("jobs", "New job for you", "{what} in {place}. Open to accept.", "உங்களுக்குப் புதிய வேலை", "{what}, {place}. ஏற்கத் திறக்கவும்."),
    "job_confirmed": ("jobs", "Worker accepted", "{place} accepted your {what} request.", "பணியாளர் ஏற்றார்", "{place}: {what}"),
    "job_declined": ("jobs", "Worker could not accept", "{place}: {what}. Try another worker.", "ஏற்கப்படவில்லை", "{place}: {what}. வேறு பணியாளரை முயலவும்."),
    "job_in_progress": ("jobs", "Work started", "{place}: {what}", "வேலை தொடங்கியது", "{place}: {what}"),
    "job_completed": ("jobs", "Work finished", "{place}: {what}", "வேலை முடிந்தது", "{place}: {what}"),
    "job_cancelled": ("jobs", "Job cancelled", "{what}, {place}", "வேலை ரத்தானது", "{what}, {place}"),
    "worker_approved": ("jobs", "You are listed", "People can book you now.", "நீங்கள் பட்டியலில் உள்ளீர்கள்", "மக்கள் இப்போது உங்களை முன்பதிவு செய்யலாம்."),
    "worker_rejected": ("jobs", "Listing not approved", "Change the details and send it again.", "பதிவு ஏற்கப்படவில்லை", "விவரங்களை மாற்றி மீண்டும் அனுப்பவும்."),
    "listing_waiting": ("listing-review", "Something to check", "{title} is waiting to be approved.", "சரிபார்க்க வேண்டும்", "{title} ஒப்புதலுக்குக் காத்திருக்கிறது."),
    "listing_approved": ("listing-mine", "Your post is live", "{title}", "உங்கள் பதிவு வெளியானது", "{title}"),
    "listing_rejected": ("listing-mine", "Post not approved", "{title}: {reason}", "பதிவு ஏற்கப்படவில்லை", "{title}: {reason}"),
    "application_new": ("applications", "Someone applied", "For your job: {title}", "ஒருவர் விண்ணப்பித்தார்", "{title}"),
    "application_selected": ("applications", "You were selected", "{title}. They may call you.", "நீங்கள் தேர்வு செய்யப்பட்டீர்கள்", "{title}"),
    "application_declined": ("applications", "Not selected this time", "{title}", "இம்முறை தேர்வாகவில்லை", "{title}"),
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


def message_alert(session: Session, sender: dict, recipient_id: str) -> None:
    """One alert for a run of messages, not one for each. It never shows the words."""
    recent = session.scalars(select(AlertRecord).where(
        AlertRecord.user_id == recipient_id, AlertRecord.code == "message", AlertRecord.read.is_(False),
        AlertRecord.created_at > datetime.now(UTC) - timedelta(minutes=10))).all()
    if not any(r.data.get("id") == sender["id"] for r in recent):
        notify(session, [recipient_id], "message", id=sender["id"], what=sender["full_name"])


def follow_alert(session: Session, follower: dict, followed_id: str) -> None:
    """Following, unfollowing and following again tells them once a day at most."""
    recent = session.scalars(select(AlertRecord).where(AlertRecord.user_id == followed_id, AlertRecord.code == "follow",
                                                       AlertRecord.created_at > datetime.now(UTC) - timedelta(days=1))).all()
    if not any(r.data.get("id") == follower["id"] for r in recent):
        notify(session, [followed_id], "follow", id=follower["id"], what=follower["full_name"])


def broadcast(session: Session, title: str, body: str) -> None:
    """A city announcement, to every browser that agreed. Phones fetch it themselves."""
    try:
        text = json.dumps({"title": title, "body": body[:240], "go": "alerts"})
        messages = [({"endpoint": b.endpoint, "keys": {"p256dh": b.p256dh, "auth": b.auth}}, text)
                    for b in session.scalars(select(PushSubscriptionRecord))]
        if messages:
            _pool.submit(_send, sessionmaker(session.get_bind()), _private(session), messages)
    except Exception as error:
        session.rollback()
        log.warning("Announcement push failed: %s", type(error).__name__)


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
    if not any(session.scalar(select(func.count()).select_from(t).where(t.user_id == user["id"])) for t in (PushSubscriptionRecord, PhoneRecord)):
        raise HTTPException(status_code=409, detail={"code": "no_browser", "message": "Turn on alerts on this device first."})
    notify(session, [user["id"]], "test")


class PhoneLink(BaseModel):
    key: str | None = Field(default=None, min_length=40, max_length=60)
    language: Literal["en", "ta"] = "en"


class PhoneKey(BaseModel):
    key: str = Field(max_length=60)


class PhoneLinked(PhoneKey):
    now: datetime


class PhoneAlert(BaseModel):
    id: str
    title: str
    body: str
    go: str


class PhoneAlerts(BaseModel):
    now: datetime
    items: list[PhoneAlert]


def _hash(key: str) -> str:
    return hashlib.sha256(key.encode()).hexdigest()


@router.post("/push/phones", response_model=PhoneLinked, dependencies=[Depends(phone_limiter)])
def link_phone(payload: PhoneLink, session: Db, user: Annotated[dict | None, Depends(get_optional_user)]) -> PhoneLinked:
    """Gives a phone its own key, or hands a known phone to whoever is signed in on it now."""
    session.execute(delete(PhoneRecord).where(PhoneRecord.seen_at < datetime.now(UTC) - timedelta(days=KEEP_DAYS)))
    record = session.get(PhoneRecord, _hash(payload.key)) if payload.key else None
    key = payload.key if record else secrets.token_urlsafe(32)
    if record is None:
        record = PhoneRecord(key_hash=_hash(key))
        session.add(record)
    record.user_id, record.language, record.seen_at = user["id"] if user else None, payload.language, datetime.now(UTC)
    session.commit()
    return PhoneLinked(key=key, now=record.seen_at)


@router.post("/push/phones/remove", status_code=status.HTTP_204_NO_CONTENT)
def unlink_phone(payload: PhoneKey, session: Db) -> None:
    session.execute(delete(PhoneRecord).where(PhoneRecord.key_hash == _hash(payload.key)))
    session.commit()


@router.get("/push/phones/alerts", response_model=PhoneAlerts)
def phone_alerts(session: Db, x_phone_key: Annotated[str, Header(max_length=60)], after: datetime) -> PhoneAlerts:
    """What this phone has not been told yet. The key opens nothing else."""
    phone = session.get(PhoneRecord, _hash(x_phone_key))
    if phone is None:
        raise HTTPException(status_code=401, detail={"code": "unknown_phone", "message": "Turn on alerts again."})
    now = datetime.now(UTC)
    after = max(after if after.tzinfo else after.replace(tzinfo=UTC), now - timedelta(days=2))
    items = [PhoneAlert(id=a.id, title=a.title, body=a.body[:240], go="alerts") for a in session.scalars(
        select(AnnouncementRecord).where(AnnouncementRecord.created_at > after, or_(AnnouncementRecord.expires_at.is_(None), AnnouncementRecord.expires_at > now))
        .order_by(AnnouncementRecord.created_at.desc()).limit(3))]
    if phone.user_id:
        for r in session.scalars(select(AlertRecord).where(
                AlertRecord.user_id == phone.user_id, AlertRecord.read.is_(False), AlertRecord.created_at > after)
                .order_by(AlertRecord.created_at.desc()).limit(8)):
            if r.code in WORDS:
                title, body, go = words(r.code, r.data, phone.language)
                items.append(PhoneAlert(id=r.id, title=title, body=body, go=go))
    phone.seen_at = now
    session.commit()
    # Look back a little next time, for anything still being saved. The phone skips repeats.
    return PhoneAlerts(now=now - timedelta(seconds=30), items=items)
