from __future__ import annotations

import base64
import hashlib
import hmac
import io
import json
import os
import re
from datetime import UTC, datetime, timedelta
from pathlib import Path
from uuid import uuid4

from PIL import Image, ImageOps, UnidentifiedImageError
from sqlalchemy.orm import Session

from .models import MediaRecord
from .schemas import MediaUploadIntent, MediaUploadRequest

MEDIA_ROOT = Path(
    os.getenv("MEDIA_ROOT", Path(__file__).resolve().parents[1] / "media_uploads")
).resolve()
MEDIA_ROOT.mkdir(parents=True, exist_ok=True)
UPLOAD_SECRET = os.getenv("MEDIA_UPLOAD_SECRET", os.getenv("JWT_SECRET", "development-only-change-me"))

ALLOWED_TYPES = {
    "image/jpeg": (10 * 1024 * 1024, ".jpg"),
    "image/png": (10 * 1024 * 1024, ".png"),
    "image/webp": (10 * 1024 * 1024, ".webp"),
    "video/mp4": (50 * 1024 * 1024, ".mp4"),
}
EICAR_MARKER = b"X5O!P%@AP[4\\PZX54(P^)7CC)7}$EICAR"


def _encode(value: bytes) -> str:
    return base64.urlsafe_b64encode(value).decode().rstrip("=")


def _decode(value: str) -> bytes:
    return base64.urlsafe_b64decode(value + "=" * (-len(value) % 4))


def create_upload_token(media_id: str, owner_id: str, expires_at: datetime) -> str:
    payload = _encode(
        json.dumps(
            {"media_id": media_id, "owner_id": owner_id, "exp": int(expires_at.timestamp())},
            separators=(",", ":"),
        ).encode()
    )
    signature = _encode(hmac.new(UPLOAD_SECRET.encode(), payload.encode(), hashlib.sha256).digest())
    return f"{payload}.{signature}"


def verify_upload_token(token: str, media_id: str, owner_id: str) -> None:
    try:
        payload, signature = token.split(".", 1)
        expected = _encode(
            hmac.new(UPLOAD_SECRET.encode(), payload.encode(), hashlib.sha256).digest()
        )
        if not hmac.compare_digest(signature, expected):
            raise ValueError("invalid_upload_token")
        claims = json.loads(_decode(payload))
        if claims["media_id"] != media_id or claims["owner_id"] != owner_id:
            raise ValueError("invalid_upload_token")
        if int(claims["exp"]) < int(datetime.now(UTC).timestamp()):
            raise ValueError("expired_upload_token")
    except (KeyError, TypeError, json.JSONDecodeError, ValueError) as error:
        if isinstance(error, ValueError) and str(error) in {
            "invalid_upload_token",
            "expired_upload_token",
        }:
            raise
        raise ValueError("invalid_upload_token") from None


def create_intent(
    session: Session, owner_id: str, payload: MediaUploadRequest
) -> MediaUploadIntent:
    allowed = ALLOWED_TYPES.get(payload.content_type.lower())
    if not allowed:
        raise ValueError("unsupported_media_type")
    max_size, _ = allowed
    if payload.size_bytes > max_size:
        raise ValueError("media_too_large")
    media_id = str(uuid4())
    safe_name = re.sub(r"[^a-zA-Z0-9._ -]", "_", Path(payload.original_name).name)[:180]
    record = MediaRecord(
        id=media_id,
        owner_id=owner_id,
        purpose=payload.purpose,
        original_name=safe_name or "upload",
        content_type=payload.content_type.lower(),
        declared_size_bytes=payload.size_bytes,
        status="pending",
    )
    session.add(record)
    session.commit()
    expires_at = datetime.now(UTC) + timedelta(minutes=15)
    return MediaUploadIntent(
        media_id=media_id,
        upload_url=f"/api/v1/media/{media_id}/content",
        upload_token=create_upload_token(media_id, owner_id, expires_at),
        expires_at=expires_at,
        max_size_bytes=max_size,
    )


def _validate_signature(content_type: str, data: bytes) -> None:
    valid = {
        "image/jpeg": data.startswith(b"\xff\xd8\xff"),
        "image/png": data.startswith(b"\x89PNG\r\n\x1a\n"),
        "image/webp": len(data) >= 12 and data[:4] == b"RIFF" and data[8:12] == b"WEBP",
        "video/mp4": len(data) >= 12 and data[4:8] == b"ftyp",
    }.get(content_type, False)
    if not valid:
        raise ValueError("media_signature_mismatch")
    if data.startswith((b"MZ", b"\x7fELF")) or EICAR_MARKER in data:
        raise ValueError("unsafe_media")


def _sanitize_image(content_type: str, data: bytes) -> bytes:
    try:
        with Image.open(io.BytesIO(data)) as source:
            source.verify()
        with Image.open(io.BytesIO(data)) as source:
            image = ImageOps.exif_transpose(source)
            image.thumbnail((2400, 2400), Image.Resampling.LANCZOS)
            output = io.BytesIO()
            if content_type == "image/png":
                image.save(output, format="PNG", optimize=True)
            elif content_type == "image/webp":
                image.convert("RGB").save(output, format="WEBP", quality=82, method=6)
            else:
                image.convert("RGB").save(
                    output, format="JPEG", quality=84, optimize=True, progressive=True
                )
            return output.getvalue()
    except (Image.DecompressionBombError, UnidentifiedImageError, OSError):
        raise ValueError("invalid_image") from None


def finalize_upload(session: Session, media_id: str, token: str, data: bytes) -> MediaRecord:
    record = session.get(MediaRecord, media_id)
    if not record:
        raise KeyError("media_not_found")
    verify_upload_token(token, record.id, record.owner_id)
    if record.status != "pending":
        raise ValueError("upload_already_finalized")
    max_size, extension = ALLOWED_TYPES[record.content_type]
    if not data or len(data) > max_size or len(data) > record.declared_size_bytes + 64 * 1024:
        record.status = "rejected"
        session.commit()
        raise ValueError("media_size_mismatch")
    try:
        _validate_signature(record.content_type, data)
        cleaned = _sanitize_image(record.content_type, data) if record.content_type.startswith("image/") else data
    except ValueError:
        record.status = "rejected"
        session.commit()
        raise
    digest = hashlib.sha256(cleaned).hexdigest()
    storage_key = f"{record.owner_id}/{record.id}{extension}"
    target = (MEDIA_ROOT / storage_key).resolve()
    if MEDIA_ROOT not in target.parents:
        raise ValueError("invalid_storage_key")
    target.parent.mkdir(parents=True, exist_ok=True)
    temporary = target.with_suffix(target.suffix + ".tmp")
    temporary.write_bytes(cleaned)
    os.replace(temporary, target)
    record.size_bytes = len(cleaned)
    record.sha256 = digest
    record.storage_key = storage_key
    record.status = "clean"
    session.commit()
    return record


def claim_media(
    session: Session,
    media_ids: list[str],
    owner_id: str | None,
    purpose: str,
    target_id: str,
) -> list[MediaRecord]:
    if not media_ids:
        return []
    if not owner_id:
        raise ValueError("media_owner_required")
    records: list[MediaRecord] = []
    for media_id in dict.fromkeys(media_ids):
        record = session.get(MediaRecord, media_id)
        if (
            not record
            or record.owner_id != owner_id
            or record.purpose != purpose
            or record.status != "clean"
            or record.post_id
            or record.complaint_id
        ):
            raise ValueError("media_not_attachable")
        if purpose == "post":
            record.post_id = target_id
        else:
            record.complaint_id = target_id
        records.append(record)
    return records


def media_path(record: MediaRecord) -> Path:
    if record.status != "clean" or not record.storage_key:
        raise ValueError("media_unavailable")
    path = (MEDIA_ROOT / record.storage_key).resolve()
    if MEDIA_ROOT not in path.parents or not path.is_file():
        raise ValueError("media_unavailable")
    return path
