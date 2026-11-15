from sqlalchemy import create_engine
from sqlalchemy.orm import Session

from app.db import Base
from app.repositories import ComplaintRepository
from app.schemas import ComplaintCreate, ComplaintStatus


def test_persistent_complaint_lifecycle():
    engine = create_engine("sqlite:///:memory:")
    Base.metadata.create_all(engine)
    with Session(engine, expire_on_commit=False) as session:
        repository = ComplaintRepository(session)
        created = repository.create(
            ComplaintCreate(
                title="Broken streetlight near school",
                category="Streetlight",
                description="The streetlight has been off for three nights.",
                locality="Nagercoil",
            )
        )
        assert created.acknowledgement == "community_submitted"
        assert [item.id for item in repository.list()] == [created.id]
        reviewed = repository.update_status(
            created.id,
            ComplaintStatus.awaiting_review,
            "u-admin",
            None,
            "Queued for evidence review.",
        )
        assert reviewed.status == ComplaintStatus.awaiting_review
        fetched = repository.get(created.id)
        assert fetched is not None
        assert fetched.reference == created.reference
    engine.dispose()
