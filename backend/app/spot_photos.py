"""Visitor photos of tourist spots: private until a moderator approves them.

Images are re-encoded (which drops EXIF, including GPS) and kept in the
database, because the web host's disk is wiped on every restart.
"""

import io
from datetime import datetime
from uuid import uuid4

from PIL import Image, ImageOps, UnidentifiedImageError
from pydantic import BaseModel, Field
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from .events_catalog import EVENTS
from .models import BoardPostRecord, UserProfileRecord, CityEventRecord, ComplaintRecord, PostRecord, SalonRecord, SalonServiceRecord, SpotPhotoRecord
from .trust import add_audit

MAX_UPLOAD_BYTES = 12 * 1024 * 1024
MAX_PIXELS = 60_000_000
MAX_PENDING_PER_USER = 10
# Free Postgres is 1 GB, so stop well before the photos could fill it.
MAX_TOTAL_BYTES = 600 * 1024 * 1024
FORMATS = {"JPEG", "PNG", "WEBP"}

SPOT_IDS = frozenset({
    "vivekananda-rock",
    "thiruvalluvar-statue",
    "gandhi-mandapam",
    "sunrise-point",
    "tsunami-memorial",
    "kanyakumari-lighthouse",
    "our-lady-of-ransom",
    "wax-museum",
    "kanyakumari-beach",
    "padmanabhapuram-palace",
    "suchindram-temple",
    "nagaraja-temple",
    "vattakottai-fort",
    "udayagiri-fort",
    "thirparappu-falls",
    "pechiparai-dam",
    "muttom-point",
    "kumarakoil",
    "rasthakaadu-beach",
    "sanguthurai-beach",
    "maruthwamalai",
    "manakudy-estuary",
    "colachel",
    "thengapattinam",
    "eraniel-palace",
    "perunchani-dam",
    "kalikesam",
    "keeriparai",
    "chittar-dam",
    "kodayar-dam",
    "kumari-amman-temple",
    "kamarajar-memorial",
    "mathur-aqueduct",
    "chitharal",
})


class SpotPhoto(BaseModel):
    id: str
    spot_id: str
    name: str
    caption: str
    status: str
    review_note: str | None = None
    created_at: datetime


class PhotoDecision(BaseModel):
    approve: bool
    review_note: str | None = Field(default=None, max_length=300)


def _jpeg(image: Image.Image, side: int, quality: int) -> bytes:
    copy = image.copy()
    copy.thumbnail((side, side), Image.Resampling.LANCZOS)
    # A fresh canvas guarantees no metadata is carried over.
    clean = Image.new("RGB", copy.size, "white")
    clean.paste(copy)
    out = io.BytesIO()
    clean.save(out, format="JPEG", quality=quality, optimize=True, progressive=True)
    return out.getvalue()


def process(data: bytes) -> tuple[bytes, bytes]:
    try:
        with Image.open(io.BytesIO(data)) as source:
            if source.format not in FORMATS:
                raise ValueError("invalid_image")
            if source.width * source.height > MAX_PIXELS:
                raise ValueError("image_too_large")
            if min(source.size) < 400:
                raise ValueError("image_too_small")
            source.draft("RGB", (2048, 2048))
            image = ImageOps.exif_transpose(source).convert("RGB")
        return _jpeg(image, 2048, 82), _jpeg(image, 560, 76)
    except (Image.DecompressionBombError, UnidentifiedImageError, OSError, SyntaxError):
        raise ValueError("invalid_image") from None


def schema(r: SpotPhotoRecord) -> SpotPhoto:
    return SpotPhoto(id=r.id, spot_id=r.spot_id, name=r.name, caption=r.caption,
                     status=r.status, review_note=r.review_note, created_at=r.created_at)


# Every festival in the calendar, whatever the year.
FESTIVALS = frozenset(e["id"].rsplit("-", 1)[0] for e in EVENTS)

# A salon can have many photos: "salon:<id>". One photo can belong to a post or a problem report: "post:<id>", "report:<id>".
TARGETS = {"board": (BoardPostRecord, "author_id", "photo_url"), "post": (PostRecord, "author_id", "image_url"), "report": (ComplaintRecord, "reporter_id", "photo_url"),
           "event": (CityEventRecord, "submitted_by", "photo_url"),
           "avatar": (UserProfileRecord, "user_id", "avatar_url")}


class SpotPhotoRepository:
    def __init__(self, session: Session):
        self.session = session

    def _list(self, *where, newest: bool = True, limit: int = 60) -> list[SpotPhoto]:
        order = SpotPhotoRecord.created_at.desc() if newest else SpotPhotoRecord.created_at
        rows = self.session.scalars(select(SpotPhotoRecord).where(*where).order_by(order).limit(limit))
        return [schema(r) for r in rows]

    def _target(self, spot_id: str):
        """The post or report a photo belongs to, with its owner and photo fields."""
        kind, _, target_id = spot_id.partition(":")
        if kind not in TARGETS or not target_id:
            return None
        model, owner, field = TARGETS[kind]
        record = self.session.get(model, target_id)
        return (record, owner, field) if record is not None else None

    def _show(self, record: SpotPhotoRecord, visible: bool) -> None:
        target = self._target(record.spot_id)
        if target is None:
            return
        owner_record, _, field = target
        url = f"/api/v1/spot-photos/{record.id}/image"
        if visible:
            setattr(owner_record, field, url)
        elif getattr(owner_record, field) == url:
            setattr(owner_record, field, None)

    def approved(self, spot_id: str | None, limit: int) -> list[SpotPhoto]:
        where = [SpotPhotoRecord.status == "approved"]
        if spot_id and spot_id.startswith(("salon:", "fest:")):
            where.append(SpotPhotoRecord.spot_id == spot_id)
        else:
            where.append(~SpotPhotoRecord.spot_id.contains(":"))
            if spot_id:
                where.append(SpotPhotoRecord.spot_id == spot_id)
        return self._list(*where, limit=limit)

    def mine(self, user_id: str) -> list[SpotPhoto]:
        return self._list(SpotPhotoRecord.user_id == user_id)

    def pending(self) -> list[SpotPhoto]:
        return self._list(SpotPhotoRecord.status == "pending", newest=False)

    def get(self, photo_id: str) -> SpotPhotoRecord:
        record = self.session.get(SpotPhotoRecord, photo_id)
        if record is None:
            raise KeyError("photo_not_found")
        return record

    def check_quota(self, user_id: str) -> None:
        waiting = self.session.scalar(
            select(func.count()).select_from(SpotPhotoRecord)
            .where(SpotPhotoRecord.user_id == user_id, SpotPhotoRecord.status == "pending"))
        if waiting >= MAX_PENDING_PER_USER:
            raise ValueError("too_many_pending")
        if (self.session.scalar(select(func.sum(SpotPhotoRecord.size_bytes))) or 0) >= MAX_TOTAL_BYTES:
            raise ValueError("storage_full")

    def add(self, user: dict, spot_id: str, caption: str, data: bytes) -> SpotPhoto:
        if spot_id.startswith("salon:"):
            salon = self.session.get(SalonRecord, spot_id[6:])
            if salon is None or not (salon.status == "approved" or salon.owner_id == user["id"]):
                raise ValueError("invalid_spot")
        elif spot_id.startswith("fest:"):
            # Photos of a yearly festival from past years, from anyone.
            if spot_id[5:] not in FESTIVALS:
                raise ValueError("invalid_spot")
        elif spot_id.startswith("item:"):
            # A room, vehicle, dish or product: only its owner may show it.
            item = self.session.get(SalonServiceRecord, spot_id[5:])
            salon = self.session.get(SalonRecord, item.salon_id) if item else None
            if salon is None or salon.owner_id != user["id"]:
                raise ValueError("invalid_spot")
        elif spot_id.startswith("avatar:"):
            # A profile picture: only your own, and a new one replaces the old.
            if spot_id[7:] != user["id"]:
                raise ValueError("invalid_spot")
            if self.session.get(UserProfileRecord, user["id"]) is None:
                self.session.add(UserProfileRecord(user_id=user["id"]))
            for old in self.session.scalars(select(SpotPhotoRecord).where(
                    SpotPhotoRecord.spot_id == spot_id, SpotPhotoRecord.status == "pending")):
                self.session.delete(old)
            self.session.flush()
        elif spot_id not in SPOT_IDS:
            target = self._target(spot_id)
            if target is None or getattr(target[0], target[1]) != user["id"]:
                raise ValueError("invalid_spot")
            if self.session.scalar(select(func.count()).select_from(SpotPhotoRecord).where(
                    SpotPhotoRecord.spot_id == spot_id, SpotPhotoRecord.status != "rejected")):
                raise ValueError("already_has_photo")
        self.check_quota(user["id"])
        image, thumb = process(data)
        record = SpotPhotoRecord(
            id=str(uuid4()), user_id=user["id"], spot_id=spot_id, name=user["full_name"],
            caption=caption.strip(), image=image, thumb=thumb,
            size_bytes=len(image) + len(thumb), status="pending")
        self.session.add(record)
        self.session.commit()
        return schema(record)

    def delete(self, photo_id: str, user_id: str) -> None:
        record = self.get(photo_id)
        if record.user_id != user_id:
            raise KeyError("photo_not_found")
        self._show(record, False)
        self.session.delete(record)
        self.session.commit()

    def decide(self, photo_id: str, reviewer_id: str, approve: bool, note: str | None) -> SpotPhoto:
        record = self.get(photo_id)
        # An approved photo can still be taken down later.
        if record.status == "rejected" or (record.status == "approved" and approve):
            raise ValueError("already_decided")
        if not approve and not (note and note.strip()):
            raise ValueError("reason_required")
        record.status = "approved" if approve else "rejected"
        record.review_note = note
        if approve and record.spot_id.startswith("avatar:"):
            for old in self.session.scalars(select(SpotPhotoRecord).where(
                    SpotPhotoRecord.spot_id == record.spot_id, SpotPhotoRecord.id != record.id, SpotPhotoRecord.status == "approved")):
                self.session.delete(old)
        self._show(record, approve)
        if not approve:
            # Keep the decision, not the picture.
            record.image = record.thumb = b""
            record.size_bytes = 0
        add_audit(self.session, reviewer_id, f"spot_photo.{record.status}", "spot_photo",
                  record.id, {"spot": record.spot_id})
        self.session.commit()
        return schema(record)
