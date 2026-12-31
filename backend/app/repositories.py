from __future__ import annotations

from datetime import UTC, datetime, timedelta
from uuid import uuid4

import math

from sqlalchemy import func, or_, select
from sqlalchemy.orm import Session

from .models import (
    SpotPhotoRecord,
    CommentRecord,
    ComplaintHistoryRecord,
    ComplaintRecord,
    FollowRecord,
    FmStationRecord,
    EventRecord,
    JobRecord,
    LikeRecord,
    NewsRecord,
    PlaceRecord,
    PlaceReviewRecord,
    PostRecord,
    SavedPostRecord,
    RentalRecord,
    ServiceBookingRecord,
    ServiceProviderRecord,
    ThreadRecord,
    UserRecord,
)
from .schemas import (
    Author,
    Badge,
    BookingCreate,
    BookingStatus,
    BookingUpdate,
    CommentCreate,
    CommentResponse,
    Complaint,
    ComplaintCreate,
    ComplaintStatus,
    EngagementResponse,
    FollowResponse,
    FmStation,
    JobListing,
    LocalEvent,
    LocalNews,
    CategoryCount,
    Place,
    PlaceReview,
    PlaceReviewCreate,
    PlaceSubmission,
    Post,
    PostCreate,
    RentalListing,
    Provider,
    ServiceBooking,
    ThreadCreate,
    ThreadPost,
)
from .store import ALLOWED_TRANSITIONS
from .media_service import claim_media
from .places_catalog import CATEGORIES, distance_km
from .trust import add_audit


BOOKING_TRANSITIONS = {
    BookingStatus.requested: {
        BookingStatus.confirmed,
        BookingStatus.cancelled,
        BookingStatus.declined,
    },
    BookingStatus.confirmed: {
        BookingStatus.in_progress,
        BookingStatus.cancelled,
    },
    BookingStatus.in_progress: {
        BookingStatus.completed,
        BookingStatus.cancelled,
    },
    BookingStatus.completed: set(),
    BookingStatus.cancelled: set(),
    BookingStatus.declined: set(),
}


def complaint_schema(record: ComplaintRecord) -> Complaint:
    return Complaint(
        id=record.id,
        reference=record.reference,
        title=record.title,
        category=record.category,
        description=record.description,
        locality=record.locality,
        status=ComplaintStatus(record.status),
        acknowledgement=record.acknowledgement,
        department=record.department,
        latitude=record.latitude,
        longitude=record.longitude,
        photo_url=record.photo_url,
        created_at=record.created_at,
        updated_at=record.updated_at,
    )


# A post by a person drops off the list after this long, so old jobs and rooms do not linger.
LISTING_DAYS = 60


def _current(record):
    return or_(record.posted_by.is_(None), record.created_at >= datetime.now(UTC) - timedelta(days=LISTING_DAYS))


class ComplaintRepository:
    def __init__(self, session: Session):
        self.session = session

    def list(self, status_filter: str | None = None) -> list[Complaint]:
        query = select(ComplaintRecord).where(ComplaintRecord.hidden == "").order_by(ComplaintRecord.created_at.desc())
        if status_filter:
            query = query.where(ComplaintRecord.status == status_filter)
        records = self.session.scalars(query).all()
        return [complaint_schema(record) for record in records]

    def mine(self, reporter_id: str) -> "list[Complaint]":
        records = self.session.scalars(
            select(ComplaintRecord).where(ComplaintRecord.reporter_id == reporter_id, ComplaintRecord.hidden != "deleted")
            .order_by(ComplaintRecord.created_at.desc()).limit(100)).all()
        return [complaint_schema(record) for record in records]

    def get(self, complaint_id: str) -> Complaint | None:
        record = self.session.get(ComplaintRecord, complaint_id)
        return complaint_schema(record) if record and not record.hidden else None

    def create(self, payload: ComplaintCreate, reporter_id: str | None = None) -> Complaint:
        stamp = datetime.now(UTC)
        sequence = self.session.scalar(select(func.count()).select_from(ComplaintRecord)) or 0
        complaint_id = str(uuid4())
        record = ComplaintRecord(
            id=complaint_id,
            reference=f"NK-{stamp:%y%m%d}-{sequence + 1:04d}",
            title=payload.title,
            category=payload.category,
            description=payload.description,
            locality=payload.locality,
            reporter_id=reporter_id,
            show_name=payload.show_name,
            # About 10 metres: enough to find a pothole.
            latitude=None if payload.latitude is None else round(payload.latitude, 4),
            longitude=None if payload.longitude is None else round(payload.longitude, 4),
            status=ComplaintStatus.submitted.value,
            acknowledgement="community_submitted",
            created_at=stamp,
            updated_at=stamp,
        )
        claim_media(
            self.session, payload.media_ids, reporter_id, "complaint", complaint_id
        )
        self.session.add(record)
        self.session.commit()
        return complaint_schema(record)

    def update_status(
        self,
        complaint_id: str,
        next_status: ComplaintStatus,
        actor_id: str,
        department: str | None,
        public_note: str | None,
    ) -> Complaint:
        record = self.session.get(ComplaintRecord, complaint_id)
        if not record:
            raise KeyError("not_found")
        current = ComplaintStatus(record.status)
        if next_status not in ALLOWED_TRANSITIONS.get(current, set()):
            raise ValueError("invalid_transition")
        record.status = next_status.value
        record.updated_at = datetime.now(UTC)
        if department is not None:
            record.department = department
        if next_status in {
            ComplaintStatus.assigned,
            ComplaintStatus.in_progress,
            ComplaintStatus.resolved,
            ComplaintStatus.closed,
        }:
            record.acknowledgement = "officially_acknowledged"
        self.session.add(
            ComplaintHistoryRecord(
                complaint_id=record.id,
                from_status=current.value,
                to_status=next_status.value,
                actor_id=actor_id,
                public_note=public_note,
            )
        )
        add_audit(
            self.session,
            actor_id,
            "complaint.status_changed",
            "complaint",
            record.id,
            {"from": current.value, "to": next_status.value, "department": record.department},
        )
        self.session.commit()
        return complaint_schema(record)


class CommunityRepository:
    def __init__(self, session: Session):
        self.session = session

    @staticmethod
    def author_schema(record: UserRecord) -> Author:
        return Author(
            id=record.id,
            name=record.full_name,
            username=record.username,
            badge=Badge(record.badge),
            locality=record.locality,
        )

    def post_schema(self, record: PostRecord, viewer_id: str | None = None) -> Post:
        author = self.session.get(UserRecord, record.author_id)
        if not author:
            raise KeyError("author_not_found")
        likes = self.session.scalar(
            select(func.count()).select_from(LikeRecord).where(LikeRecord.post_id == record.id)
        ) or 0
        comments = self.session.scalar(
            select(func.count()).select_from(CommentRecord).where(CommentRecord.post_id == record.id)
        ) or 0
        liked_by_viewer = bool(
            viewer_id and self.session.get(LikeRecord, (record.id, viewer_id))
        )
        saved_by_viewer = bool(
            viewer_id and self.session.get(SavedPostRecord, (record.id, viewer_id))
        )
        author_followed_by_viewer = bool(
            viewer_id
            and viewer_id != record.author_id
            and self.session.get(FollowRecord, (viewer_id, record.author_id))
        )
        return Post(
            id=record.id,
            author=self.author_schema(author),
            category=record.category,
            body=record.body,
            location=record.location,
            image_url=record.image_url,
            likes=likes,
            comments=comments,
            created_at=record.created_at,
            official_source=record.official_source,
            liked_by_viewer=liked_by_viewer,
            saved_by_viewer=saved_by_viewer,
            author_followed_by_viewer=author_followed_by_viewer,
        )

    def list_posts(
        self, tab: str = "for_you", limit: int = 20, viewer_id: str | None = None
    ) -> list[Post]:
        query = select(PostRecord).order_by(PostRecord.created_at.desc()).limit(limit)
        if tab == "official":
            query = query.where(PostRecord.official_source.is_not(None))
        elif tab == "following":
            followed_ids = select(FollowRecord.followed_id).where(
                FollowRecord.follower_id == viewer_id
            )
            query = query.where(PostRecord.author_id.in_(followed_ids))
        elif tab == "problems":
            query = query.where(PostRecord.category.ilike("%issue%"))
        elif tab == "travel":
            query = query.where(PostRecord.category.ilike("%tour%"))
        records = self.session.scalars(query).all()
        return [self.post_schema(record, viewer_id) for record in records]

    def own_posts(self, user_id: str, saved: bool, limit: int = 60) -> list[Post]:
        query = select(PostRecord).order_by(PostRecord.created_at.desc()).limit(limit)
        if saved:
            query = query.where(PostRecord.id.in_(
                select(SavedPostRecord.post_id).where(SavedPostRecord.user_id == user_id)))
        else:
            query = query.where(PostRecord.author_id == user_id)
        return [self.post_schema(record, user_id) for record in self.session.scalars(query)]

    def profile_counts(self, user_id: str) -> dict[str, int]:
        def count(model, *where) -> int:
            return self.session.scalar(select(func.count()).select_from(model).where(*where)) or 0

        return {
            "posts": count(PostRecord, PostRecord.author_id == user_id),
            "followers": count(FollowRecord, FollowRecord.followed_id == user_id),
            "following": count(FollowRecord, FollowRecord.follower_id == user_id),
            "photos": count(SpotPhotoRecord, SpotPhotoRecord.user_id == user_id, SpotPhotoRecord.status == "approved"),
        }

    def create_post(self, author_id: str, payload: PostCreate) -> Post:
        post_id = str(uuid4())
        media = claim_media(
            self.session, payload.media_ids, author_id, "post", post_id
        )
        record = PostRecord(
            id=post_id,
            author_id=author_id,
            category=payload.category,
            body=payload.body,
            location=payload.location,
            image_url=(
                f"/api/v1/media/{media[0].id}" if media else payload.image_url
            ),
            place_id=payload.place_id,
            created_at=datetime.now(UTC),
        )
        self.session.add(record)
        self.session.commit()
        return self.post_schema(record)

    def list_comments(self, post_id: str) -> list[CommentResponse]:
        records = self.session.scalars(
            select(CommentRecord)
            .where(CommentRecord.post_id == post_id)
            .order_by(CommentRecord.created_at)
        ).all()
        result: list[CommentResponse] = []
        for record in records:
            author = self.session.get(UserRecord, record.author_id)
            if author:
                result.append(
                    CommentResponse(
                        id=record.id,
                        post_id=record.post_id,
                        author=self.author_schema(author),
                        body=record.body,
                        parent_id=record.parent_id,
                        created_at=record.created_at,
                    )
                )
        return result

    def add_comment(
        self, post_id: str, author_id: str, payload: CommentCreate
    ) -> CommentResponse:
        if not self.session.get(PostRecord, post_id):
            raise KeyError("post_not_found")
        if payload.parent_id:
            parent = self.session.get(CommentRecord, payload.parent_id)
            if not parent or parent.post_id != post_id:
                raise KeyError("parent_not_found")
        record = CommentRecord(
            id=str(uuid4()),
            post_id=post_id,
            author_id=author_id,
            parent_id=payload.parent_id,
            body=payload.body,
        )
        self.session.add(record)
        self.session.commit()
        author = self.session.get(UserRecord, author_id)
        if not author:
            raise KeyError("author_not_found")
        return CommentResponse(
            id=record.id,
            post_id=record.post_id,
            author=self.author_schema(author),
            body=record.body,
            parent_id=record.parent_id,
            created_at=record.created_at,
        )

    def toggle_like(self, post_id: str, user_id: str) -> EngagementResponse:
        if not self.session.get(PostRecord, post_id):
            raise KeyError("post_not_found")
        record = self.session.get(LikeRecord, (post_id, user_id))
        if record:
            self.session.delete(record)
            active = False
        else:
            self.session.add(LikeRecord(post_id=post_id, user_id=user_id))
            active = True
        self.session.commit()
        count = self.session.scalar(
            select(func.count()).select_from(LikeRecord).where(LikeRecord.post_id == post_id)
        ) or 0
        return EngagementResponse(active=active, count=count)

    def toggle_save(self, post_id: str, user_id: str) -> EngagementResponse:
        if not self.session.get(PostRecord, post_id):
            raise KeyError("post_not_found")
        record = self.session.get(SavedPostRecord, (post_id, user_id))
        if record:
            self.session.delete(record)
            active = False
        else:
            self.session.add(SavedPostRecord(post_id=post_id, user_id=user_id))
            active = True
        self.session.commit()
        count = self.session.scalar(
            select(func.count())
            .select_from(SavedPostRecord)
            .where(SavedPostRecord.post_id == post_id)
        ) or 0
        return EngagementResponse(active=active, count=count)

    def toggle_follow(self, follower_id: str, followed_id: str) -> FollowResponse:
        if follower_id == followed_id:
            raise ValueError("cannot_follow_self")
        if not self.session.get(UserRecord, followed_id):
            raise KeyError("user_not_found")
        record = self.session.get(FollowRecord, (follower_id, followed_id))
        if record:
            self.session.delete(record)
            following = False
        else:
            self.session.add(
                FollowRecord(follower_id=follower_id, followed_id=followed_id)
            )
            following = True
        self.session.commit()
        return FollowResponse(following=following)

    def list_place_posts(self, place: PlaceRecord, limit: int = 30) -> list[Post]:
        query = (
            select(PostRecord)
            .where(
                (PostRecord.place_id == place.id)
                | (PostRecord.location.ilike(f"%{place.locality}%"))
                | (PostRecord.location.ilike(f"%{place.name}%"))
            )
            .order_by(PostRecord.created_at.desc())
            .limit(limit)
        )
        return [self.post_schema(record) for record in self.session.scalars(query)]


class PlaceRepository:
    def __init__(self, session: Session):
        self.session = session

    @staticmethod
    def place_schema(record: PlaceRecord, distance: float | None = None) -> Place:
        return Place(
            id=record.id,
            name=record.name,
            category=record.category,
            locality=record.locality,
            summary=record.summary,
            distance_km=round(distance, 1) if distance is not None else None,
            open_now=record.open_now,
            rating=record.rating,
            review_count=record.review_count,
            price_range=record.price_range,
            image_url=record.image_url,
            latitude=record.latitude,
            longitude=record.longitude,
            address=record.address,
            phone=record.phone,
            website=record.website,
            hours=record.hours,
            video_url=record.video_url,
            source=record.source,
            status=record.status,
            review_note=record.review_note,
        )

    def list(
        self,
        category: str | None = None,
        q: str | None = None,
        lat: float | None = None,
        lng: float | None = None,
        radius_km: float | None = None,
        limit: int = 1000,
    ) -> list[Place]:
        query = select(PlaceRecord).where(PlaceRecord.status == "approved")
        if category:
            query = query.where(func.lower(PlaceRecord.category) == category.lower())
        if q and q.strip():
            term = q.strip().lower()
            query = query.where(
                or_(
                    func.lower(PlaceRecord.name).contains(term, autoescape=True),
                    func.lower(PlaceRecord.locality).contains(term, autoescape=True),
                    func.lower(PlaceRecord.summary).contains(term, autoescape=True),
                )
            )
        near = lat is not None and lng is not None
        if near and radius_km:
            span = radius_km / 111.0
            lng_span = span / max(0.2, math.cos(math.radians(lat)))
            query = query.where(
                PlaceRecord.latitude.between(lat - span, lat + span),
                PlaceRecord.longitude.between(lng - lng_span, lng + lng_span),
            )
        if not near:
            query = query.order_by(PlaceRecord.rating.desc(), PlaceRecord.name).limit(limit)
            return [self.place_schema(item) for item in self.session.scalars(query)]
        scored = [
            (distance_km(lat, lng, item.latitude, item.longitude), item)
            for item in self.session.scalars(query)
        ]
        if radius_km:
            scored = [pair for pair in scored if pair[0] <= radius_km]
        scored.sort(key=lambda pair: pair[0])
        return [self.place_schema(item, gap) for gap, item in scored[:limit]]

    def category_counts(self) -> list[CategoryCount]:
        rows = self.session.execute(
            select(PlaceRecord.category, func.count(PlaceRecord.id))
            .where(PlaceRecord.status == "approved")
            .group_by(PlaceRecord.category)
        ).all()
        order = {name: index for index, name in enumerate(CATEGORIES)}
        return [
            CategoryCount(category=name, count=count)
            for name, count in sorted(rows, key=lambda row: (order.get(row[0], 99), row[0]))
        ]

    # -- community submissions -------------------------------------------------
    def submit(self, user_id: str, payload: PlaceSubmission) -> Place:
        if payload.category not in CATEGORIES:
            raise ValueError("invalid_category")
        pending = self.session.scalar(
            select(func.count(PlaceRecord.id)).where(
                PlaceRecord.submitted_by == user_id, PlaceRecord.status == "pending"
            )
        )
        if (pending or 0) >= 10:
            raise ValueError("too_many_pending")
        nearby = self.session.scalars(
            select(PlaceRecord).where(
                func.lower(PlaceRecord.name) == payload.name.strip().lower(),
                PlaceRecord.status.in_(("approved", "pending")),
                PlaceRecord.latitude.between(payload.latitude - 0.001, payload.latitude + 0.001),
                PlaceRecord.longitude.between(payload.longitude - 0.001, payload.longitude + 0.001),
            )
        ).first()
        if nearby:
            raise ValueError("duplicate_place")
        record = PlaceRecord(
            id=str(uuid4()),
            name=payload.name.strip(),
            category=payload.category,
            locality=payload.locality.strip(),
            summary=payload.summary.strip(),
            latitude=payload.latitude,
            longitude=payload.longitude,
            address=payload.address,
            phone=payload.phone,
            website=payload.website,
            hours=payload.hours,
            video_url=payload.video_url,
            status="pending",
            source="community",
            submitted_by=user_id,
        )
        self.session.add(record)
        self.session.commit()
        return self.place_schema(record)

    def my_submissions(self, user_id: str) -> list[Place]:
        rows = self.session.scalars(
            select(PlaceRecord)
            .where(PlaceRecord.submitted_by == user_id)
            .order_by(PlaceRecord.created_at.desc())
        )
        return [self.place_schema(row) for row in rows]

    def pending(self, limit: int = 100) -> list[Place]:
        rows = self.session.scalars(
            select(PlaceRecord)
            .where(PlaceRecord.status == "pending")
            .order_by(PlaceRecord.created_at)
            .limit(limit)
        )
        return [self.place_schema(row) for row in rows]

    def decide(self, place_id: str, reviewer_id: str, approve: bool, note: str | None) -> Place:
        record = self.session.get(PlaceRecord, place_id)
        if record is None:
            raise KeyError("place_not_found")
        if record.status != "pending":
            raise ValueError("already_decided")
        if not approve and not (note and note.strip()):
            raise ValueError("reason_required")
        record.status = "approved" if approve else "rejected"
        record.review_note = note
        add_audit(
            self.session, reviewer_id,
            "place.approved" if approve else "place.rejected",
            "place", record.id, {"name": record.name, "category": record.category},
        )
        self.session.commit()
        return self.place_schema(record)

    def get_record(self, place_id: str) -> PlaceRecord:
        record = self.session.get(PlaceRecord, place_id)
        if not record or record.status != "approved":
            raise KeyError("place_not_found")
        return record

    def get(self, place_id: str) -> Place:
        return self.place_schema(self.get_record(place_id))

    def list_reviews(self, place_id: str) -> list[PlaceReview]:
        self.get_record(place_id)
        records = self.session.scalars(
            select(PlaceReviewRecord)
            .where(PlaceReviewRecord.place_id == place_id)
            .order_by(PlaceReviewRecord.created_at.desc())
        ).all()
        result: list[PlaceReview] = []
        for record in records:
            author = self.session.get(UserRecord, record.author_id)
            if author:
                result.append(
                    PlaceReview(
                        id=record.id,
                        place_id=record.place_id,
                        author=CommunityRepository.author_schema(author),
                        rating=record.rating,
                        body=record.body,
                        created_at=record.created_at,
                    )
                )
        return result

    def add_review(
        self, place_id: str, author_id: str, payload: PlaceReviewCreate
    ) -> PlaceReview:
        place = self.get_record(place_id)
        existing = self.session.scalar(
            select(PlaceReviewRecord).where(
                PlaceReviewRecord.place_id == place_id,
                PlaceReviewRecord.author_id == author_id,
            )
        )
        if existing:
            existing.rating = payload.rating
            existing.body = payload.body
            record = existing
        else:
            record = PlaceReviewRecord(
                id=str(uuid4()),
                place_id=place_id,
                author_id=author_id,
                rating=payload.rating,
                body=payload.body,
            )
            self.session.add(record)
        self.session.flush()
        aggregate = self.session.execute(
            select(func.avg(PlaceReviewRecord.rating), func.count())
            .select_from(PlaceReviewRecord)
            .where(PlaceReviewRecord.place_id == place_id)
        ).one()
        place.rating = round(float(aggregate[0] or 0), 1)
        place.review_count = int(aggregate[1])
        self.session.commit()
        author = self.session.get(UserRecord, author_id)
        if not author:
            raise KeyError("author_not_found")
        return PlaceReview(
            id=record.id,
            place_id=record.place_id,
            author=CommunityRepository.author_schema(author),
            rating=record.rating,
            body=record.body,
            created_at=record.created_at,
        )


class ServiceRepository:
    def __init__(self, session: Session):
        self.session = session

    @staticmethod
    def provider_schema(record: ServiceProviderRecord) -> Provider:
        return Provider(
            id=record.id,
            name=record.name,
            category=record.category,
            locality=record.locality,
            rating=record.rating,
            jobs_completed=record.jobs_completed,
            availability=record.availability,
            starting_price=record.starting_price,
            description=record.description,
            service_area=record.service_area,
            average_response_minutes=record.average_response_minutes,
            is_available=record.is_available,
            is_verified=record.is_verified,
        )

    def list_providers(
        self, category: str | None = None, locality: str | None = None
    ) -> list[Provider]:
        query = select(ServiceProviderRecord).where(
            ServiceProviderRecord.is_available.is_(True),
            # A worker's own listing shows only after it has been checked.
            or_(ServiceProviderRecord.is_verified.is_(True), ServiceProviderRecord.provider_user_id.is_(None)),
        )
        if category:
            query = query.where(
                ServiceProviderRecord.category.ilike(f"%{category}%")
            )
        if locality:
            query = query.where(
                ServiceProviderRecord.locality.ilike(f"%{locality}%")
            )
        query = query.order_by(
            ServiceProviderRecord.is_verified.desc(),
            ServiceProviderRecord.rating.desc(),
        )
        return [self.provider_schema(item) for item in self.session.scalars(query)]

    def get_provider(self, provider_id: str) -> ServiceProviderRecord:
        record = self.session.get(ServiceProviderRecord, provider_id)
        if not record:
            raise KeyError("provider_not_found")
        return record

    def booking_schema(self, record: ServiceBookingRecord) -> ServiceBooking:
        provider = self.get_provider(record.provider_id)
        return ServiceBooking(
            id=record.id,
            customer_id=record.customer_id,
            customer_name=getattr(self.session.get(UserRecord, record.customer_id), "full_name", ""),
            provider_id=record.provider_id,
            provider_name=provider.name,
            worker_user_id=provider.provider_user_id,
            service_type=record.service_type,
            description=record.description,
            locality=record.locality,
            preferred_at=record.preferred_at,
            status=BookingStatus(record.status),
            quoted_price=record.quoted_price,
            created_at=record.created_at,
            updated_at=record.updated_at,
        )

    def create_booking(
        self, customer_id: str, payload: BookingCreate
    ) -> ServiceBooking:
        provider = self.get_provider(payload.provider_id)
        unchecked = provider.provider_user_id is not None and not provider.is_verified
        if not provider.is_available or unchecked or provider.provider_user_id == customer_id:
            raise ValueError("provider_unavailable")
        record = ServiceBookingRecord(
            id=str(uuid4()),
            customer_id=customer_id,
            provider_id=provider.id,
            service_type=payload.service_type,
            description=payload.description,
            locality=payload.locality,
            preferred_at=payload.preferred_at,
            status=BookingStatus.requested.value,
        )
        self.session.add(record)
        self.session.commit()
        return self.booking_schema(record)

    def list_bookings(self, user_id: str, roles: list[str]) -> list[ServiceBooking]:
        query = select(ServiceBookingRecord)
        if not ({"operator", "admin"} & set(roles)):
            provider_ids = select(ServiceProviderRecord.id).where(
                ServiceProviderRecord.provider_user_id == user_id
            )
            query = query.where(
                (ServiceBookingRecord.customer_id == user_id)
                | (ServiceBookingRecord.provider_id.in_(provider_ids))
            )
        query = query.order_by(ServiceBookingRecord.created_at.desc())
        return [self.booking_schema(item) for item in self.session.scalars(query)]

    def update_booking(
        self,
        booking_id: str,
        actor_id: str,
        actor_roles: list[str],
        payload: BookingUpdate,
    ) -> ServiceBooking:
        record = self.session.get(ServiceBookingRecord, booking_id)
        if not record:
            raise KeyError("booking_not_found")
        provider = self.get_provider(record.provider_id)
        is_operator = bool({"operator", "admin"} & set(actor_roles))
        is_provider = provider.provider_user_id == actor_id
        is_customer = record.customer_id == actor_id
        if is_customer and not (is_operator or is_provider):
            if payload.status != BookingStatus.cancelled:
                raise PermissionError("customer_can_only_cancel")
        elif not (is_operator or is_provider):
            raise PermissionError("booking_forbidden")
        current = BookingStatus(record.status)
        if payload.status not in BOOKING_TRANSITIONS[current]:
            raise ValueError("invalid_booking_transition")
        record.status = payload.status.value
        if payload.quoted_price is not None:
            record.quoted_price = payload.quoted_price
        record.updated_at = datetime.now(UTC)
        self.session.commit()
        return self.booking_schema(record)


class ContentRepository:
    def __init__(self, session: Session):
        self.session = session

    def list_threads(self, limit: int = 50) -> list[ThreadPost]:
        records = self.session.scalars(
            select(ThreadRecord)
            .order_by(ThreadRecord.created_at.desc())
            .limit(limit)
        ).all()
        result: list[ThreadPost] = []
        for record in records:
            author = self.session.get(UserRecord, record.author_id)
            if author:
                result.append(
                    ThreadPost(
                        id=record.id,
                        author=CommunityRepository.author_schema(author),
                        body=record.body,
                        reply_count=record.reply_count,
                        repost_count=record.repost_count,
                        like_count=record.like_count,
                        created_at=record.created_at,
                    )
                )
        return result

    def create_thread(self, author_id: str, payload: ThreadCreate) -> ThreadPost:
        record = ThreadRecord(
            id=str(uuid4()), author_id=author_id, body=payload.body
        )
        self.session.add(record)
        self.session.commit()
        author = self.session.get(UserRecord, author_id)
        if not author:
            raise KeyError("author_not_found")
        return ThreadPost(
            id=record.id,
            author=CommunityRepository.author_schema(author),
            body=record.body,
            reply_count=record.reply_count,
            repost_count=record.repost_count,
            like_count=record.like_count,
            created_at=record.created_at,
        )

    def list_jobs(self, locality: str | None = None) -> list[JobListing]:
        query = select(JobRecord).where(JobRecord.is_active.is_(True), JobRecord.status == "approved", _current(JobRecord))
        if locality:
            query = query.where(JobRecord.locality.ilike(f"%{locality}%"))
        return [
            JobListing(
                id=item.id,
                title=item.title,
                company=item.company,
                category=item.category,
                locality=item.locality,
                pay=item.pay,
                description=item.description,
                is_verified=item.is_verified,
                phone=item.phone,
                takes_applications=item.posted_by is not None,
            )
            for item in self.session.scalars(query.order_by(JobRecord.created_at.desc()))
        ]

    def list_rentals(self, rental_type: str | None = None) -> list[RentalListing]:
        query = select(RentalRecord).where(RentalRecord.is_available.is_(True), RentalRecord.status == "approved", _current(RentalRecord))
        if rental_type:
            query = query.where(func.lower(RentalRecord.rental_type) == rental_type.lower())
        return [
            RentalListing(
                id=item.id,
                title=item.title,
                rental_type=item.rental_type,
                locality=item.locality,
                price=item.price,
                details=item.details,
                contact_name=item.contact_name,
                is_verified=item.is_verified,
                is_available=item.is_available,
                phone=item.phone,
            )
            for item in self.session.scalars(query.order_by(RentalRecord.created_at.desc()))
        ]

    def list_events(self) -> list[LocalEvent]:
        return [
            LocalEvent(
                id=item.id,
                title=item.title,
                venue=item.venue,
                locality=item.locality,
                starts_at=item.starts_at,
                summary=item.summary,
                category=item.category,
                is_verified=item.is_verified,
            )
            for item in self.session.scalars(
                select(EventRecord).order_by(EventRecord.starts_at)
            )
        ]

    def list_news(self, limit: int = 30) -> list[LocalNews]:
        return [
            LocalNews(
                id=item.id,
                category=item.category,
                title=item.title,
                summary=item.summary,
                source=item.source,
                locality=item.locality,
                published_at=item.published_at,
                is_verified=item.is_verified,
            )
            for item in self.session.scalars(
                select(NewsRecord)
                .order_by(NewsRecord.published_at.desc())
                .limit(limit)
            )
        ]

    def list_fm_stations(self) -> list[FmStation]:
        return [
            FmStation(
                id=item.id,
                name=item.name,
                frequency=item.frequency,
                description=item.description,
                stream_url=item.stream_url,
                is_live=item.is_live,
            )
            for item in self.session.scalars(select(FmStationRecord))
        ]

