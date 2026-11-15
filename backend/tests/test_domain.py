import pytest
from sqlalchemy import create_engine
from sqlalchemy.orm import Session

from app.db import Base
from app.schemas import ComplaintCreate, ComplaintStatus
from app.security import (
    authenticate,
    issue_tokens,
    register,
    rotate_refresh,
    seed_identity,
)
from app.store import complaints, create_complaint, update_complaint_status


def test_authentication_and_refresh_rotation():
    engine = create_engine("sqlite:///:memory:")
    Base.metadata.create_all(engine)
    with Session(engine, expire_on_commit=False) as session:
        seed_identity(session)
        user = authenticate(session, "admin", "Admin@123")
        assert user is not None
        _, refresh, _ = issue_tokens(session, user)
        created = register(
            session,
            "new_citizen",
            "New Citizen",
            "Citizen@456",
            "Suchindram",
        )
        assert created["roles"] == ["citizen"]
        rotated_user, _, next_refresh, _ = rotate_refresh(session, refresh)
        assert rotated_user["id"] == user["id"]
        assert next_refresh != refresh
    with Session(engine, expire_on_commit=False) as session:
        assert authenticate(session, "admin", "Admin@123") is not None
        persisted = authenticate(session, "new_citizen", "Citizen@456")
        assert persisted is not None
        assert persisted["locality"] == "Suchindram"
        with pytest.raises(Exception):
            rotate_refresh(session, refresh)
    engine.dispose()


def test_create_complaint_is_community_submitted():
    complaint = create_complaint(ComplaintCreate(title="Broken light near school", category="Streetlight", description="The light has been out for three nights.", locality="Nagercoil"))
    assert complaint.reference.startswith("NK-")
    assert complaint.acknowledgement == "community_submitted"


def test_valid_status_transition_is_recorded():
    complaint = next(item for item in complaints if item.id == "c3")
    complaint.status = ComplaintStatus.awaiting_review
    updated = update_complaint_status("c3", ComplaintStatus.verified, "u-admin", None, "Evidence reviewed.")
    assert updated.status == ComplaintStatus.verified


def test_invalid_status_transition_is_rejected():
    complaint = next(item for item in complaints if item.id == "c3")
    complaint.status = ComplaintStatus.awaiting_review
    with pytest.raises(ValueError, match="invalid_transition"):
        update_complaint_status("c3", ComplaintStatus.closed, "u-admin", None, None)
