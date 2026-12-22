import os
from collections.abc import Iterator
from datetime import UTC, datetime, timedelta

from sqlalchemy import create_engine, func, inspect, select, text
from sqlalchemy.orm import DeclarativeBase, Session, sessionmaker


class Base(DeclarativeBase):
    pass


database_url = os.getenv("DATABASE_URL", "sqlite:///./namma_kumari.sqlite3")
for _prefix in ("postgresql://", "postgres://"):
    if database_url.startswith(_prefix):
        database_url = "postgresql+psycopg://" + database_url[len(_prefix):]
connect_args = {"check_same_thread": False} if database_url.startswith("sqlite") else {}
engine = create_engine(database_url, pool_pre_ping=True, pool_recycle=240, connect_args=connect_args)
session_factory = sessionmaker(engine, expire_on_commit=False)


def get_session() -> Iterator[Session]:
    with session_factory() as session:
        yield session


def initialize_database() -> None:
    from .models import (
        ComplaintRecord,
        EventRecord,
        FmStationRecord,
        JobRecord,
        NewsRecord,
        PlaceRecord,
        PostRecord,
        RentalRecord,
        ServiceProviderRecord,
        ThreadRecord,
    )

    if os.getenv("AUTO_CREATE_DB", "true").lower() != "true":
        return
    Base.metadata.create_all(engine)
    if database_url.startswith("sqlite"):
        columns = {item["name"] for item in inspect(engine).get_columns("posts_app")}
        if "place_id" not in columns:
            with engine.begin() as connection:
                connection.execute(
                    text("ALTER TABLE posts_app ADD COLUMN place_id VARCHAR(36)")
                )
                connection.execute(
                    text(
                        "CREATE INDEX IF NOT EXISTS ix_posts_app_place_id "
                        "ON posts_app (place_id)"
                    )
                )
    if database_url.startswith("sqlite"):
        # Dev convenience only: production schema changes go through Alembic.
        existing = {item["name"] for item in inspect(engine).get_columns("places_app")}
        additions = {
            "address": "VARCHAR(200)", "phone": "VARCHAR(60)", "website": "VARCHAR(300)",
            "hours": "VARCHAR(200)", "video_url": "VARCHAR(500)",
            "status": "VARCHAR(12) NOT NULL DEFAULT 'approved'",
            "source": "VARCHAR(16) NOT NULL DEFAULT 'curated'",
            "osm_ref": "VARCHAR(24)", "submitted_by": "VARCHAR(36)", "review_note": "TEXT",
        }
        with engine.begin() as connection:
            for column, ddl in additions.items():
                if column not in existing:
                    connection.execute(text(f"ALTER TABLE places_app ADD COLUMN {column} {ddl}"))
    if os.getenv("SEED_DEMO_DATA", "true").lower() != "true":
        return
    with session_factory() as session:
        from .security import seed_identity

        seed_identity(session)
        from .store import complaints, places, posts, providers

        complaint_count = session.scalar(
            select(func.count()).select_from(ComplaintRecord)
        )
        if not complaint_count:
            session.add_all(
                [
                    ComplaintRecord(
                        id=item.id,
                        reference=item.reference,
                        title=item.title,
                        category=item.category,
                        description=item.description,
                        locality=item.locality,
                        status=item.status.value,
                        acknowledgement=item.acknowledgement,
                        department=item.department,
                        created_at=item.created_at,
                        updated_at=item.updated_at,
                    )
                    for item in complaints
                ]
            )
        post_count = session.scalar(select(func.count()).select_from(PostRecord))
        if not post_count:
            session.add_all(
                [
                    PostRecord(
                        id=item.id,
                        author_id=item.author.id,
                        category=item.category,
                        body=item.body,
                        location=item.location,
                        image_url=item.image_url,
                        official_source=item.official_source,
                        created_at=item.created_at,
                    )
                    for item in posts
                ]
            )
        for item in places:
            if session.get(PlaceRecord, item.id) is None:
                session.add(
                    PlaceRecord(
                        id=item.id,
                        name=item.name,
                        category=item.category,
                        locality=item.locality,
                        summary=item.summary,
                        rating=item.rating,
                        review_count=item.review_count,
                        price_range=item.price_range,
                        image_url=item.image_url,
                        latitude=item.latitude,
                        longitude=item.longitude,
                        open_now=item.open_now,
                    )
                )
        for item in providers:
            if session.get(ServiceProviderRecord, item.id) is None:
                session.add(
                    ServiceProviderRecord(
                        id=item.id,
                        name=item.name,
                        category=item.category,
                        locality=item.locality,
                        description=f"Verified {item.category.lower()} serving {item.locality} and nearby areas.",
                        service_area=f"{item.locality} and nearby localities",
                        rating=item.rating,
                        jobs_completed=item.jobs_completed,
                        availability=item.availability,
                        average_response_minutes=30 if "today" in item.availability.lower() else 180,
                        starting_price=item.starting_price,
                        is_available=True,
                        is_verified=True,
                    )
                )
        content_seeds = [
            ThreadRecord(
                id="t1",
                author_id="u-arun",
                body="Has anyone reported the damaged railing near the old railway bridge?",
                reply_count=18,
                repost_count=4,
                like_count=31,
            ),
            ThreadRecord(
                id="t2",
                author_id="u-maria",
                body="The new evening bus timing from Vadasery was very useful today.",
                reply_count=11,
                repost_count=2,
                like_count=46,
            ),
            JobRecord(
                id="j1",
                title="Front Desk Executive",
                company="Coastal Care Hospital",
                category="Jobs",
                locality="Nagercoil",
                pay="₹14K–₹18K / month",
                description="Patient reception and appointment coordination.",
                is_verified=True,
            ),
            JobRecord(
                id="j2",
                title="Flutter Developer",
                company="Kumari Digital Studio",
                category="Jobs",
                locality="Nagercoil",
                pay="₹25K–₹40K / month",
                description="Build and maintain mobile community products.",
                is_verified=True,
            ),
            RentalRecord(
                id="r1",
                title="2 BHK Family Home",
                rental_type="Homes",
                locality="Ramanputhoor",
                price="₹12,000 / month",
                details="2 bed · 2 bath · Available now",
                contact_name="Verified owner",
                is_verified=True,
            ),
            RentalRecord(
                id="r2",
                title="Women’s PG",
                rental_type="PG",
                locality="Vadasery",
                price="₹6,500 / month",
                details="Food · Wi-Fi · Security",
                contact_name="Verified manager",
                is_verified=True,
            ),
            EventRecord(
                id="e1",
                title="Nanjil Food & Culture Festival",
                venue="Town Hall Ground",
                locality="Nagercoil",
                starts_at=datetime.now(UTC) + timedelta(days=7),
                summary="Local food, crafts and cultural performances.",
                category="Culture",
                is_verified=True,
            ),
            NewsRecord(
                id="n1",
                category="City",
                title="Traffic diversion announced near Vadasery junction",
                summary="Temporary changes will be active during evening road work.",
                source="Namma Kumari Desk",
                locality="Nagercoil",
                is_verified=True,
            ),
            FmStationRecord(
                id="fm1",
                name="Kumari FM",
                frequency="91.2",
                description="Local music and city updates",
                is_live=True,
            ),
            FmStationRecord(
                id="fm2",
                name="Nagercoil Radio",
                frequency="93.5",
                description="Tamil hits and dedications",
                is_live=True,
            ),
        ]
        for item in content_seeds:
            if session.get(type(item), item.id) is None:
                session.add(item)
        session.commit()
