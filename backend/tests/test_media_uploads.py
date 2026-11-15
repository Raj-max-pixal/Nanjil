import io

import pytest
from PIL import Image
from sqlalchemy import create_engine
from sqlalchemy.orm import Session

from app import media_service
from app.db import Base
from app.models import MediaRecord
from app.repositories import CommunityRepository
from app.schemas import MediaUploadRequest, PostCreate
from app.security import seed_identity


def png_bytes() -> bytes:
    output = io.BytesIO()
    Image.new("RGB", (48, 32), (83, 53, 203)).save(output, format="PNG")
    return output.getvalue()


def test_signed_media_upload_is_sanitized_and_claimed(tmp_path, monkeypatch):
    monkeypatch.setattr(media_service, "MEDIA_ROOT", tmp_path.resolve())
    engine = create_engine("sqlite:///:memory:")
    Base.metadata.create_all(engine)
    with Session(engine, expire_on_commit=False) as session:
        seed_identity(session)
        content = png_bytes()
        intent = media_service.create_intent(
            session,
            "u-maria",
            MediaUploadRequest(
                original_name="sunrise.png",
                content_type="image/png",
                size_bytes=len(content),
                purpose="post",
            ),
        )
        uploaded = media_service.finalize_upload(
            session, intent.media_id, intent.upload_token, content
        )
        assert uploaded.status == "clean"
        assert uploaded.sha256
        assert media_service.media_path(uploaded).is_file()

        post = CommunityRepository(session).create_post(
            "u-maria",
            PostCreate(
                body="Sunrise from Kanyakumari this morning.",
                category="Tourism",
                media_ids=[intent.media_id],
            ),
        )
        assert post.image_url == f"/api/v1/media/{intent.media_id}"
        assert session.get(MediaRecord, intent.media_id).post_id == post.id
    engine.dispose()


def test_media_rejects_content_that_does_not_match_declared_type(
    tmp_path, monkeypatch
):
    monkeypatch.setattr(media_service, "MEDIA_ROOT", tmp_path.resolve())
    engine = create_engine("sqlite:///:memory:")
    Base.metadata.create_all(engine)
    with Session(engine, expire_on_commit=False) as session:
        seed_identity(session)
        intent = media_service.create_intent(
            session,
            "u-maria",
            MediaUploadRequest(
                original_name="not-a-photo.jpg",
                content_type="image/jpeg",
                size_bytes=64,
                purpose="post",
            ),
        )
        with pytest.raises(ValueError, match="media_signature_mismatch"):
            media_service.finalize_upload(
                session, intent.media_id, intent.upload_token, b"MZ" + b"0" * 62
            )
        assert session.get(MediaRecord, intent.media_id).status == "rejected"
    engine.dispose()
