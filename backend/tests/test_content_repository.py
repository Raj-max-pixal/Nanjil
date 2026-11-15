from datetime import UTC, datetime

from sqlalchemy import create_engine
from sqlalchemy.orm import Session

from app.db import Base
from app.models import (
    EventRecord,
    FmStationRecord,
    JobRecord,
    NewsRecord,
    RentalRecord,
)
from app.repositories import ContentRepository
from app.schemas import ThreadCreate
from app.security import seed_identity


def test_local_content_hub_and_persistent_threads():
    engine = create_engine("sqlite:///:memory:")
    Base.metadata.create_all(engine)
    with Session(engine, expire_on_commit=False) as session:
        seed_identity(session)
        session.add_all(
            [
                JobRecord(id="j", title="Designer", company="Studio", category="Jobs", locality="Nagercoil", pay="₹20K", description="Design work", is_verified=True),
                RentalRecord(id="r", title="Room", rental_type="PG", locality="Nagercoil", price="₹5K", details="Wi-Fi", contact_name="Owner", is_verified=True),
                EventRecord(id="e", title="Meetup", venue="Hall", locality="Nagercoil", starts_at=datetime.now(UTC), summary="Community meetup", category="Community", is_verified=True),
                NewsRecord(id="n", category="City", title="Update", summary="Local update", source="Desk", locality="Nagercoil", is_verified=True),
                FmStationRecord(id="f", name="Kumari FM", frequency="91.2", description="Local radio", is_live=True),
            ]
        )
        session.commit()
        repository = ContentRepository(session)
        thread = repository.create_thread(
            "u-maria", ThreadCreate(body="A persistent community update.")
        )
        assert repository.list_threads()[0].id == thread.id
        assert repository.list_jobs("Nagercoil")[0].title == "Designer"
        assert repository.list_rentals("PG")[0].title == "Room"
        assert repository.list_events()[0].title == "Meetup"
        assert repository.list_news()[0].source == "Desk"
        assert repository.list_fm_stations()[0].frequency == "91.2"
    engine.dispose()
