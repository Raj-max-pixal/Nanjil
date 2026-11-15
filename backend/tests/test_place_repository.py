from sqlalchemy import create_engine
from sqlalchemy.orm import Session

from app.db import Base
from app.models import PlaceRecord
from app.repositories import PlaceRepository
from app.schemas import PlaceReviewCreate
from app.security import seed_identity


def test_place_listing_and_review_aggregation():
    engine = create_engine("sqlite:///:memory:")
    Base.metadata.create_all(engine)
    with Session(engine, expire_on_commit=False) as session:
        seed_identity(session)
        session.add(
            PlaceRecord(
                id="l-test",
                name="Community Market",
                category="Markets",
                locality="Nagercoil",
                summary="A local market.",
                rating=0,
                review_count=0,
                price_range="₹20+",
                latitude=8.18,
                longitude=77.41,
                open_now=True,
            )
        )
        session.commit()
        repository = PlaceRepository(session)
        assert repository.list("Markets")[0].name == "Community Market"

        review = repository.add_review(
            "l-test",
            "u-maria",
            PlaceReviewCreate(rating=4.5, body="Fresh produce and fair prices."),
        )
        assert review.rating == 4.5
        assert repository.get("l-test").review_count == 1
        assert repository.get("l-test").rating == 4.5
        assert len(repository.list_reviews("l-test")) == 1
    engine.dispose()
