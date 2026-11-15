from sqlalchemy import create_engine
from sqlalchemy.orm import Session

from app.db import Base
from app.models import ServiceProviderRecord
from app.repositories import ServiceRepository
from app.schemas import BookingCreate, BookingStatus, BookingUpdate
from app.security import seed_identity


def test_provider_search_and_booking_lifecycle():
    engine = create_engine("sqlite:///:memory:")
    Base.metadata.create_all(engine)
    with Session(engine, expire_on_commit=False) as session:
        seed_identity(session)
        session.add(
            ServiceProviderRecord(
                id="provider-1",
                provider_user_id="u-arun",
                name="Johnson Electricals",
                category="Electrician",
                locality="Nagercoil",
                description="Residential electrical repairs.",
                service_area="Nagercoil and nearby localities",
                rating=4.9,
                jobs_completed=126,
                availability="Available today",
                average_response_minutes=30,
                starting_price=350,
                is_available=True,
                is_verified=True,
            )
        )
        session.commit()

        repository = ServiceRepository(session)
        assert repository.list_providers("electric", "Nagercoil")[0].is_verified

        booking = repository.create_booking(
            "u-maria",
            BookingCreate(
                provider_id="provider-1",
                service_type="Electrical repair",
                description="The kitchen power socket is producing sparks.",
                locality="Nagercoil",
            ),
        )
        assert booking.status == BookingStatus.requested
        assert repository.list_bookings("u-maria", ["citizen"])[0].id == booking.id

        confirmed = repository.update_booking(
            booking.id,
            "u-arun",
            ["citizen"],
            BookingUpdate(status=BookingStatus.confirmed, quoted_price=500),
        )
        assert confirmed.status == BookingStatus.confirmed
        assert confirmed.quoted_price == 500
        in_progress = repository.update_booking(
            booking.id,
            "u-arun",
            ["citizen"],
            BookingUpdate(status=BookingStatus.in_progress),
        )
        completed = repository.update_booking(
            booking.id,
            "u-arun",
            ["citizen"],
            BookingUpdate(status=BookingStatus.completed),
        )
        assert in_progress.status == BookingStatus.in_progress
        assert completed.status == BookingStatus.completed

        cancellable = repository.create_booking(
            "u-maria",
            BookingCreate(
                provider_id="provider-1",
                service_type="Electrical inspection",
                description="Please inspect the main switchboard for safety.",
                locality="Nagercoil",
            ),
        )
        cancelled = repository.update_booking(
            cancellable.id,
            "u-maria",
            ["citizen"],
            BookingUpdate(status=BookingStatus.cancelled),
        )
        assert cancelled.status == BookingStatus.cancelled
    engine.dispose()
