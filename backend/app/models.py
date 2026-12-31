from datetime import UTC, date, datetime

from sqlalchemy import (
    Boolean,
    Date,
    DateTime,
    Float,
    ForeignKey,
    Index,
    Integer,
    JSON,
    LargeBinary,
    String,
    Text,
    UniqueConstraint,
    false,
    text,
)
from sqlalchemy.orm import Mapped, deferred, mapped_column

from .db import Base


def utc_now() -> datetime:
    return datetime.now(UTC)


class UserRecord(Base):
    __tablename__ = "users_app"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    username: Mapped[str] = mapped_column(String(30), unique=True, index=True)
    full_name: Mapped[str] = mapped_column(String(100))
    password_hash: Mapped[str] = mapped_column(String(255))
    roles: Mapped[list[str]] = mapped_column(JSON, default=lambda: ["citizen"])
    badge: Mapped[str] = mapped_column(String(32), default="citizen")
    locality: Mapped[str] = mapped_column(String(100), index=True)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now
    )


class RefreshSessionRecord(Base):
    __tablename__ = "refresh_sessions_app"

    token_hash: Mapped[str] = mapped_column(String(64), primary_key=True)
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users_app.id", ondelete="CASCADE"), index=True
    )
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    revoked: Mapped[bool] = mapped_column(Boolean, default=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now
    )


class PostRecord(Base):
    __tablename__ = "posts_app"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    author_id: Mapped[str] = mapped_column(
        ForeignKey("users_app.id", ondelete="CASCADE"), index=True
    )
    category: Mapped[str] = mapped_column(String(80), index=True)
    body: Mapped[str] = mapped_column(Text)
    location: Mapped[str | None] = mapped_column(String(120), nullable=True)
    image_url: Mapped[str | None] = mapped_column(String(500), nullable=True)
    official_source: Mapped[str | None] = mapped_column(String(200), nullable=True)
    place_id: Mapped[str | None] = mapped_column(
        ForeignKey("places_app.id", ondelete="SET NULL"), nullable=True, index=True
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, index=True
    )


class CommentRecord(Base):
    __tablename__ = "comments_app"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    post_id: Mapped[str] = mapped_column(
        ForeignKey("posts_app.id", ondelete="CASCADE"), index=True
    )
    author_id: Mapped[str] = mapped_column(
        ForeignKey("users_app.id", ondelete="CASCADE"), index=True
    )
    parent_id: Mapped[str | None] = mapped_column(
        ForeignKey("comments_app.id", ondelete="CASCADE"), nullable=True
    )
    body: Mapped[str] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now
    )


class LikeRecord(Base):
    __tablename__ = "likes_app"

    post_id: Mapped[str] = mapped_column(
        ForeignKey("posts_app.id", ondelete="CASCADE"), primary_key=True
    )
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now
    )


class SavedPostRecord(Base):
    __tablename__ = "saved_posts_app"

    post_id: Mapped[str] = mapped_column(
        ForeignKey("posts_app.id", ondelete="CASCADE"), primary_key=True
    )
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now
    )


class MediaRecord(Base):
    __tablename__ = "media_app"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    owner_id: Mapped[str] = mapped_column(
        ForeignKey("users_app.id", ondelete="CASCADE"), index=True
    )
    purpose: Mapped[str] = mapped_column(String(24), index=True)
    original_name: Mapped[str] = mapped_column(String(180))
    content_type: Mapped[str] = mapped_column(String(80))
    declared_size_bytes: Mapped[int] = mapped_column(Integer)
    size_bytes: Mapped[int | None] = mapped_column(Integer, nullable=True)
    sha256: Mapped[str | None] = mapped_column(String(64), nullable=True, index=True)
    status: Mapped[str] = mapped_column(String(24), default="pending", index=True)
    storage_key: Mapped[str | None] = mapped_column(String(300), nullable=True)
    post_id: Mapped[str | None] = mapped_column(
        ForeignKey("posts_app.id", ondelete="CASCADE"), nullable=True, index=True
    )
    complaint_id: Mapped[str | None] = mapped_column(
        ForeignKey("complaints_app.id", ondelete="CASCADE"), nullable=True, index=True
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, index=True
    )


class FollowRecord(Base):
    __tablename__ = "follows_app"

    follower_id: Mapped[str] = mapped_column(
        ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True
    )
    followed_id: Mapped[str] = mapped_column(
        ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now
    )

    __table_args__ = (
        UniqueConstraint("follower_id", "followed_id", name="uq_follow_pair"),
    )


class PlaceRecord(Base):
    __tablename__ = "places_app"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    name: Mapped[str] = mapped_column(String(140), index=True)
    category: Mapped[str] = mapped_column(String(40), index=True)
    locality: Mapped[str] = mapped_column(String(100), index=True)
    summary: Mapped[str] = mapped_column(Text)
    rating: Mapped[float] = mapped_column(Float, default=0)
    review_count: Mapped[int] = mapped_column(Integer, default=0)
    price_range: Mapped[str | None] = mapped_column(String(40), nullable=True)
    image_url: Mapped[str | None] = mapped_column(String(500), nullable=True)
    latitude: Mapped[float] = mapped_column(Float)
    longitude: Mapped[float] = mapped_column(Float)
    open_now: Mapped[bool | None] = mapped_column(Boolean, nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now
    )
    address: Mapped[str | None] = mapped_column(String(200), nullable=True)
    phone: Mapped[str | None] = mapped_column(String(60), nullable=True)
    website: Mapped[str | None] = mapped_column(String(300), nullable=True)
    hours: Mapped[str | None] = mapped_column(String(200), nullable=True)
    video_url: Mapped[str | None] = mapped_column(String(500), nullable=True)
    # approved places are public; community submissions start as "pending".
    status: Mapped[str] = mapped_column(String(12), default="approved", index=True)
    # curated (hand-entered), osm (imported), community (user submission)
    source: Mapped[str] = mapped_column(String(16), default="curated")
    osm_ref: Mapped[str | None] = mapped_column(String(24), nullable=True, unique=True)
    submitted_by: Mapped[str | None] = mapped_column(String(36), nullable=True, index=True)
    review_note: Mapped[str | None] = mapped_column(Text, nullable=True)


class PlaceReviewRecord(Base):
    __tablename__ = "place_reviews_app"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    place_id: Mapped[str] = mapped_column(
        ForeignKey("places_app.id", ondelete="CASCADE"), index=True
    )
    author_id: Mapped[str] = mapped_column(
        ForeignKey("users_app.id", ondelete="CASCADE"), index=True
    )
    rating: Mapped[float] = mapped_column(Float)
    body: Mapped[str] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now
    )

    __table_args__ = (
        UniqueConstraint("place_id", "author_id", name="uq_place_review_author"),
    )


class ThreadRecord(Base):
    __tablename__ = "threads_app"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    author_id: Mapped[str] = mapped_column(
        ForeignKey("users_app.id", ondelete="CASCADE"), index=True
    )
    body: Mapped[str] = mapped_column(Text)
    reply_count: Mapped[int] = mapped_column(Integer, default=0)
    repost_count: Mapped[int] = mapped_column(Integer, default=0)
    like_count: Mapped[int] = mapped_column(Integer, default=0)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, index=True
    )


class JobRecord(Base):
    __tablename__ = "jobs_app"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    title: Mapped[str] = mapped_column(String(140))
    company: Mapped[str] = mapped_column(String(140))
    category: Mapped[str] = mapped_column(String(40), index=True)
    locality: Mapped[str] = mapped_column(String(100), index=True)
    pay: Mapped[str] = mapped_column(String(80))
    description: Mapped[str] = mapped_column(Text)
    is_verified: Mapped[bool] = mapped_column(Boolean, default=False)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)
    posted_by: Mapped[str | None] = mapped_column(String(36), nullable=True, index=True)
    phone: Mapped[str] = mapped_column(String(20), default="", server_default="")
    status: Mapped[str] = mapped_column(String(12), default="approved", server_default="approved", index=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now
    )


class RentalRecord(Base):
    __tablename__ = "rentals_app"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    title: Mapped[str] = mapped_column(String(140))
    rental_type: Mapped[str] = mapped_column(String(40), index=True)
    locality: Mapped[str] = mapped_column(String(100), index=True)
    price: Mapped[str] = mapped_column(String(80))
    details: Mapped[str] = mapped_column(Text)
    contact_name: Mapped[str] = mapped_column(String(100))
    is_verified: Mapped[bool] = mapped_column(Boolean, default=False)
    is_available: Mapped[bool] = mapped_column(Boolean, default=True)
    posted_by: Mapped[str | None] = mapped_column(String(36), nullable=True, index=True)
    phone: Mapped[str] = mapped_column(String(20), default="", server_default="")
    status: Mapped[str] = mapped_column(String(12), default="approved", server_default="approved", index=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now
    )


class EventRecord(Base):
    __tablename__ = "events_app"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    title: Mapped[str] = mapped_column(String(160))
    venue: Mapped[str] = mapped_column(String(160))
    locality: Mapped[str] = mapped_column(String(100), index=True)
    starts_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), index=True)
    summary: Mapped[str] = mapped_column(Text)
    category: Mapped[str] = mapped_column(String(40), index=True)
    is_verified: Mapped[bool] = mapped_column(Boolean, default=False)


class NewsRecord(Base):
    __tablename__ = "news_app"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    category: Mapped[str] = mapped_column(String(40), index=True)
    title: Mapped[str] = mapped_column(String(180))
    summary: Mapped[str] = mapped_column(Text)
    source: Mapped[str] = mapped_column(String(140))
    locality: Mapped[str] = mapped_column(String(100), index=True)
    published_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, index=True
    )
    is_verified: Mapped[bool] = mapped_column(Boolean, default=False)


class FmStationRecord(Base):
    __tablename__ = "fm_stations_app"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    name: Mapped[str] = mapped_column(String(100))
    frequency: Mapped[str] = mapped_column(String(20))
    description: Mapped[str] = mapped_column(String(200))
    stream_url: Mapped[str | None] = mapped_column(String(500), nullable=True)
    is_live: Mapped[bool] = mapped_column(Boolean, default=True)


class ServiceProviderRecord(Base):
    __tablename__ = "service_providers_app"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    provider_user_id: Mapped[str | None] = mapped_column(
        ForeignKey("users_app.id", ondelete="SET NULL"), nullable=True, unique=True
    )
    name: Mapped[str] = mapped_column(String(140), index=True)
    category: Mapped[str] = mapped_column(String(80), index=True)
    locality: Mapped[str] = mapped_column(String(100), index=True)
    description: Mapped[str] = mapped_column(Text)
    service_area: Mapped[str] = mapped_column(String(180))
    rating: Mapped[float] = mapped_column(Float, default=0)
    jobs_completed: Mapped[int] = mapped_column(Integer, default=0)
    availability: Mapped[str] = mapped_column(String(80))
    average_response_minutes: Mapped[int | None] = mapped_column(
        Integer, nullable=True
    )
    starting_price: Mapped[int | None] = mapped_column(Integer, nullable=True)
    is_available: Mapped[bool] = mapped_column(Boolean, default=True, index=True)
    is_verified: Mapped[bool] = mapped_column(Boolean, default=False, index=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now
    )


class ServiceBookingRecord(Base):
    __tablename__ = "service_bookings_app"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    customer_id: Mapped[str] = mapped_column(
        ForeignKey("users_app.id", ondelete="CASCADE"), index=True
    )
    provider_id: Mapped[str] = mapped_column(
        ForeignKey("service_providers_app.id", ondelete="RESTRICT"), index=True
    )
    service_type: Mapped[str] = mapped_column(String(100))
    description: Mapped[str] = mapped_column(Text)
    locality: Mapped[str] = mapped_column(String(100), index=True)
    preferred_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    status: Mapped[str] = mapped_column(String(32), default="requested", index=True)
    quoted_price: Mapped[int | None] = mapped_column(Integer, nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, index=True
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )

    __table_args__ = (
        Index("ix_service_bookings_customer_status", "customer_id", "status"),
    )


class ComplaintRecord(Base):
    __tablename__ = "complaints_app"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    reference: Mapped[str] = mapped_column(String(32), unique=True, index=True)
    title: Mapped[str] = mapped_column(String(140))
    category: Mapped[str] = mapped_column(String(80), index=True)
    description: Mapped[str] = mapped_column(Text)
    locality: Mapped[str] = mapped_column(String(120), index=True)
    status: Mapped[str] = mapped_column(String(32), index=True)
    acknowledgement: Mapped[str] = mapped_column(
        String(32), default="community_submitted"
    )
    department: Mapped[str | None] = mapped_column(String(120), nullable=True)
    reporter_id: Mapped[str | None] = mapped_column(String(36), nullable=True, index=True)
    # Where the problem is, not where the person lives. Shown publicly.
    latitude: Mapped[float | None] = mapped_column(Float, nullable=True)
    longitude: Mapped[float | None] = mapped_column(Float, nullable=True)
    photo_url: Mapped[str | None] = mapped_column(String(200), nullable=True)
    show_name: Mapped[bool] = mapped_column(Boolean, default=False, server_default=false())
    # Empty while public. "reported" waits for a moderator; "removed" and "deleted" are final.
    hidden: Mapped[str] = mapped_column(String(10), default="", server_default="")
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )

    __table_args__ = (
        Index("ix_complaints_app_queue", "status", "created_at"),
    )


class ProblemSupportRecord(Base):
    """Someone who faces the same problem."""

    __tablename__ = "problem_supports"

    problem_id: Mapped[str] = mapped_column(ForeignKey("complaints_app.id", ondelete="CASCADE"), primary_key=True)
    user_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class ProblemCommentRecord(Base):
    __tablename__ = "problem_comments"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    problem_id: Mapped[str] = mapped_column(ForeignKey("complaints_app.id", ondelete="CASCADE"), index=True)
    author_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), index=True)
    body: Mapped[str] = mapped_column(String(800))
    hidden: Mapped[str] = mapped_column(String(10), default="", server_default="")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class ComplaintHistoryRecord(Base):
    __tablename__ = "complaint_history_app"

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    complaint_id: Mapped[str] = mapped_column(String(36), index=True)
    from_status: Mapped[str | None] = mapped_column(String(32), nullable=True)
    to_status: Mapped[str] = mapped_column(String(32))
    actor_id: Mapped[str] = mapped_column(String(36), index=True)
    public_note: Mapped[str | None] = mapped_column(Text, nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now
    )


class AuditLogRecord(Base):
    """Append-only record of privileged actions (who did what, to what)."""

    __tablename__ = "audit_log_app"

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    actor_id: Mapped[str] = mapped_column(String(36), index=True)
    action: Mapped[str] = mapped_column(String(64), index=True)
    target_type: Mapped[str] = mapped_column(String(32))
    target_id: Mapped[str] = mapped_column(String(64))
    detail: Mapped[dict] = mapped_column(JSON, default=dict)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, index=True
    )


class UserProfileRecord(Base):
    """The line about themselves and the picture a person chose to show."""

    __tablename__ = "user_profiles"

    user_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True)
    bio: Mapped[str] = mapped_column(String(160), default="")
    avatar_url: Mapped[str | None] = mapped_column(String(200))


class VerificationRequestRecord(Base):
    """A user's request for a verification badge, reviewed by an administrator."""

    __tablename__ = "verification_requests_app"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("users_app.id", ondelete="CASCADE"), index=True
    )
    badge: Mapped[str] = mapped_column(String(32))
    organisation: Mapped[str | None] = mapped_column(String(160), nullable=True)
    evidence_note: Mapped[str] = mapped_column(Text)
    status: Mapped[str] = mapped_column(String(16), default="pending", index=True)
    reviewer_id: Mapped[str | None] = mapped_column(String(36), nullable=True)
    review_note: Mapped[str | None] = mapped_column(Text, nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now
    )
    reviewed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )


class ContentReportRecord(Base):
    """A user report about a post, thread, comment, listing or account."""

    __tablename__ = "content_reports_app"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    reporter_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("users_app.id", ondelete="CASCADE"), index=True
    )
    target_type: Mapped[str] = mapped_column(String(24))
    target_id: Mapped[str] = mapped_column(String(64))
    reason: Mapped[str] = mapped_column(String(32))
    detail: Mapped[str | None] = mapped_column(Text, nullable=True)
    status: Mapped[str] = mapped_column(String(16), default="open", index=True)
    reviewer_id: Mapped[str | None] = mapped_column(String(36), nullable=True)
    review_note: Mapped[str | None] = mapped_column(Text, nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now
    )
    reviewed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )

    __table_args__ = (
        UniqueConstraint(
            "reporter_id", "target_type", "target_id", name="uq_report_once_per_user"
        ),
    )


class AnnouncementRecord(Base):
    """Official public notice or alert published by an authorised account."""

    __tablename__ = "announcements_app"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    author_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("users_app.id", ondelete="CASCADE"), index=True
    )
    title: Mapped[str] = mapped_column(String(140))
    body: Mapped[str] = mapped_column(Text)
    severity: Mapped[str] = mapped_column(String(16), default="info")
    locality: Mapped[str | None] = mapped_column(String(120), nullable=True, index=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, index=True
    )
    expires_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )


class CityPersonRecord(Base):
    """An opt-in pin on the 3D "Kumari People" map (one per account)."""

    __tablename__ = "city_people"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    user_id: Mapped[str] = mapped_column(String(36), unique=True, index=True)
    name: Mapped[str] = mapped_column(String(120), default="")
    headline: Mapped[str] = mapped_column(String(80), default="")
    building: Mapped[str] = mapped_column(String(240), default="")
    town: Mapped[str] = mapped_column(String(40), index=True, default="")
    latitude: Mapped[float] = mapped_column(Float, default=0)
    longitude: Mapped[float] = mapped_column(Float, default=0)
    link: Mapped[str | None] = mapped_column(String(300), nullable=True)
    status: Mapped[str] = mapped_column(String(12), default="pending", index=True)
    review_note: Mapped[str | None] = mapped_column(Text, nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class SpotPhotoRecord(Base):
    """A visitor's photo of a tourist spot, shown only after approval."""

    __tablename__ = "spot_photos"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    user_id: Mapped[str] = mapped_column(String(36), index=True)
    spot_id: Mapped[str] = mapped_column(String(60), index=True)
    name: Mapped[str] = mapped_column(String(120), default="")
    caption: Mapped[str] = mapped_column(String(200), default="")
    # Deferred so that listing photos never loads the pictures themselves.
    image: Mapped[bytes] = deferred(mapped_column(LargeBinary))
    thumb: Mapped[bytes] = deferred(mapped_column(LargeBinary))
    size_bytes: Mapped[int] = mapped_column(Integer, default=0)
    status: Mapped[str] = mapped_column(String(12), default="pending", index=True)
    review_note: Mapped[str | None] = mapped_column(Text, nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class IdentityRecord(Base):
    """A Google, Facebook, GitHub, LinkedIn or Microsoft account that can sign in."""

    __tablename__ = "oauth_identities"

    provider: Mapped[str] = mapped_column(String(20), primary_key=True)
    subject: Mapped[str] = mapped_column(String(255), primary_key=True)
    user_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class LoginCodeRecord(Base):
    """A one-time code that hands a finished social sign-in back to the app."""

    __tablename__ = "oauth_login_codes"

    code_hash: Mapped[str] = mapped_column(String(64), primary_key=True)
    user_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"))
    challenge: Mapped[str] = mapped_column(String(64))
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), index=True)


class VaultRecord(Base):
    """The owner's document key, locked with a password the server never sees."""

    __tablename__ = "vaults"

    user_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True)
    salt: Mapped[str] = mapped_column(String(64))
    iterations: Mapped[int] = mapped_column(Integer)
    wrapped_key: Mapped[str] = mapped_column(String(200))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class VaultDocumentRecord(Base):
    """An encrypted document. Its name and type are encrypted as well."""

    __tablename__ = "vault_documents"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    user_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), index=True)
    meta: Mapped[str] = mapped_column(Text)
    data: Mapped[bytes] = deferred(mapped_column(LargeBinary))
    size_bytes: Mapped[int] = mapped_column(Integer, default=0)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class DamLevelRecord(Base):
    """One dam's reading for one day, from the state's published reports."""

    __tablename__ = "dam_levels"

    dam: Mapped[str] = mapped_column(String(40), primary_key=True)
    day: Mapped[date] = mapped_column(Date, primary_key=True, index=True)
    level_ft: Mapped[float] = mapped_column(Float)
    storage_mcft: Mapped[float] = mapped_column(Float)
    inflow_cusecs: Mapped[float | None] = mapped_column(Float)
    outflow_cusecs: Mapped[float | None] = mapped_column(Float)


class SalonRecord(Base):
    """A salon, shop or restaurant. It takes bookings or orders only once its owner has joined."""

    __tablename__ = "salons"

    id: Mapped[str] = mapped_column(String(48), primary_key=True)
    kind: Mapped[str] = mapped_column(String(16), default="salon", server_default="salon", index=True)
    name: Mapped[str] = mapped_column(String(120))
    area: Mapped[str] = mapped_column(String(80), index=True)
    address: Mapped[str] = mapped_column(String(240), default="")
    latitude: Mapped[float | None] = mapped_column(Float)
    longitude: Mapped[float | None] = mapped_column(Float)
    phone: Mapped[str] = mapped_column(String(15), default="")
    # Who it serves: "men", "women", "all", or empty when it is not known.
    serves: Mapped[str] = mapped_column(String(8), default="")
    about: Mapped[str] = mapped_column(String(600), default="")
    # Seven entries from Monday: ["09:00", "21:00"], or null when closed.
    hours: Mapped[list | None] = mapped_column(JSON)
    hours_note: Mapped[str] = mapped_column(String(80), default="")
    website: Mapped[str] = mapped_column(String(300), default="")
    source_url: Mapped[str] = mapped_column(String(300), default="")
    # Social pages: {"instagram": "https://..."}.
    links: Mapped[dict] = mapped_column(JSON, default=dict, server_default=text("'{}'"))
    # A school or college: {"stream", "items": {"fees": "..."}, "sources": [[name, link]]}.
    facts: Mapped[dict] = mapped_column(JSON, default=dict, server_default=text("'{}'"))
    # The day prices were read from the website, until an owner joins.
    prices_from: Mapped[date | None] = mapped_column(Date)
    # Food safety registration, needed to sell home-cooked food.
    fssai: Mapped[str] = mapped_column(String(14), default="", server_default="")
    owner_id: Mapped[str | None] = mapped_column(ForeignKey("users_app.id", ondelete="SET NULL"), index=True)
    status: Mapped[str] = mapped_column(String(12), default="approved", index=True)
    review_note: Mapped[str | None] = mapped_column(Text)
    taking_bookings: Mapped[bool] = mapped_column(Boolean, default=False)
    auto_confirm: Mapped[bool] = mapped_column(Boolean, default=False)
    chairs: Mapped[int] = mapped_column(Integer, default=1)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class SalonServiceRecord(Base):
    __tablename__ = "salon_services"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    salon_id: Mapped[str] = mapped_column(ForeignKey("salons.id", ondelete="CASCADE"), index=True)
    name: Mapped[str] = mapped_column(String(80))
    price: Mapped[int] = mapped_column(Integer)
    minutes: Mapped[int] = mapped_column(Integer, default=0)
    details: Mapped[str] = mapped_column(String(240), default="", server_default="")
    # What the price is for: "night", "day" or a "package" of so many days. Empty otherwise.
    unit: Mapped[str] = mapped_column(String(8), default="", server_default="")
    days: Mapped[int] = mapped_column(Integer, default=1, server_default="1")
    # Rooms or vehicles of this type, or portions left. Null means no limit.
    stock: Mapped[int | None] = mapped_column(Integer)
    # Home food: "veg", "egg" or "nonveg", and the day it is cooked.
    food: Mapped[str] = mapped_column(String(8), default="", server_default="")
    for_day: Mapped[date | None] = mapped_column(Date)
    position: Mapped[int] = mapped_column(Integer, default=0)


class SalonClaimRecord(Base):
    """Someone asking to manage a salon that is already listed."""

    __tablename__ = "salon_claims"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    salon_id: Mapped[str] = mapped_column(ForeignKey("salons.id", ondelete="CASCADE"), index=True)
    user_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), index=True)
    phone: Mapped[str] = mapped_column(String(15))
    message: Mapped[str] = mapped_column(String(400))
    status: Mapped[str] = mapped_column(String(12), default="pending", index=True)
    review_note: Mapped[str | None] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class SalonBookingRecord(Base):
    __tablename__ = "salon_bookings"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    salon_id: Mapped[str] = mapped_column(ForeignKey("salons.id", ondelete="CASCADE"), index=True)
    customer_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), index=True)
    # Copied, so a later price change does not alter what was agreed.
    service_name: Mapped[str] = mapped_column(String(80))
    price: Mapped[int] = mapped_column(Integer)
    minutes: Mapped[int] = mapped_column(Integer)
    # What was ordered from a shop: [{"name", "price", "quantity"}]. Empty for an appointment.
    items: Mapped[list | None] = mapped_column(JSON)
    # A stay or rental: which room or vehicle, how many, and the day it ends.
    item_id: Mapped[str | None] = mapped_column(String(36), index=True)
    units: Mapped[int] = mapped_column(Integer, default=1, server_default="1")
    end_day: Mapped[date | None] = mapped_column(Date)
    # The salon's own date and clock time, and minutes since midnight.
    day: Mapped[date] = mapped_column(Date, index=True)
    start_minute: Mapped[int] = mapped_column(Integer)
    customer_name: Mapped[str] = mapped_column(String(100))
    phone: Mapped[str] = mapped_column(String(15))
    note: Mapped[str] = mapped_column(String(300), default="")
    status: Mapped[str] = mapped_column(String(12), default="requested", index=True)
    reason: Mapped[str] = mapped_column(String(200), default="")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, onupdate=utc_now)


class SalonReviewRecord(Base):
    __tablename__ = "salon_reviews"

    salon_id: Mapped[str] = mapped_column(ForeignKey("salons.id", ondelete="CASCADE"), primary_key=True)
    author_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True)
    rating: Mapped[int] = mapped_column(Integer)
    # Schools and colleges: "student", "parent", "alumni" or "staff".
    role: Mapped[str] = mapped_column(String(8), default="", server_default="")
    body: Mapped[str] = mapped_column(String(800), default="")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class AlertRecord(Base):
    """Something one person should know. The words are made when it is read."""

    __tablename__ = "alerts"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    user_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), index=True)
    code: Mapped[str] = mapped_column(String(32))
    data: Mapped[dict] = mapped_column(JSON, default=dict)
    read: Mapped[bool] = mapped_column(Boolean, default=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, index=True)


class PushSubscriptionRecord(Base):
    """A browser that agreed to show alerts for the person signed in on it."""

    __tablename__ = "push_subscriptions"

    endpoint: Mapped[str] = mapped_column(String(600), primary_key=True)
    user_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), index=True)
    p256dh: Mapped[str] = mapped_column(String(120))
    auth: Mapped[str] = mapped_column(String(60))
    language: Mapped[str] = mapped_column(String(2), default="en")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class PhoneRecord(Base):
    """An Android phone that asks for its own alerts. Only a hash of its key is kept."""

    __tablename__ = "alert_phones"

    key_hash: Mapped[str] = mapped_column(String(64), primary_key=True)
    # Empty for a guest, who hears city announcements only.
    user_id: Mapped[str | None] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), nullable=True, index=True)
    language: Mapped[str] = mapped_column(String(2), default="en")
    seen_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, index=True)


class AppKeyRecord(Base):
    """Keys the server makes for itself. Never returned by the API."""

    __tablename__ = "app_keys"

    name: Mapped[str] = mapped_column(String(40), primary_key=True)
    value: Mapped[str] = mapped_column(Text)


class CityEventRecord(Base):
    """A festival, holiday or public event. ``submitted_by`` is empty for the built-in calendar."""

    __tablename__ = "city_events"

    id: Mapped[str] = mapped_column(String(48), primary_key=True)
    title: Mapped[str] = mapped_column(String(140))
    title_ta: Mapped[str] = mapped_column(String(160), default="")
    kind: Mapped[str] = mapped_column(String(12))
    basis: Mapped[str] = mapped_column(String(10))
    link: Mapped[str] = mapped_column(String(300), default="")
    place: Mapped[str] = mapped_column(String(160), default="")
    town: Mapped[str] = mapped_column(String(80))
    summary: Mapped[str] = mapped_column(String(1200), default="")
    summary_ta: Mapped[str] = mapped_column(String(1200), default="")
    day: Mapped[date] = mapped_column(Date)
    end_day: Mapped[date] = mapped_column(Date, index=True)
    time: Mapped[str] = mapped_column(String(5), default="")
    # "state" or "local" when government offices and schools are closed.
    holiday: Mapped[str] = mapped_column(String(8), default="")
    price: Mapped[str] = mapped_column(String(60), default="")
    phone: Mapped[str] = mapped_column(String(20), default="")
    photo_url: Mapped[str | None] = mapped_column(String(200))
    status: Mapped[str] = mapped_column(String(12), default="approved", index=True)
    review_note: Mapped[str | None] = mapped_column(String(300))
    cancelled: Mapped[bool] = mapped_column(Boolean, default=False)
    submitted_by: Mapped[str | None] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class EventGoingRecord(Base):
    __tablename__ = "event_going"

    event_id: Mapped[str] = mapped_column(ForeignKey("city_events.id", ondelete="CASCADE"), primary_key=True)
    user_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True)


class BoardPostRecord(Base):
    """Something lost, something found, or a request for blood."""

    __tablename__ = "board_posts"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    author_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), index=True)
    kind: Mapped[str] = mapped_column(String(8), index=True)
    # Lost and found: phone, wallet, documents... Empty for blood.
    category: Mapped[str] = mapped_column(String(16), default="")
    title: Mapped[str] = mapped_column(String(100), default="")
    details: Mapped[str] = mapped_column(String(800), default="")
    town: Mapped[str] = mapped_column(String(80))
    # Where it was lost or found, or the hospital.
    place: Mapped[str] = mapped_column(String(160))
    # The day it was lost or found, or the day blood is needed by.
    day: Mapped[date] = mapped_column(Date)
    blood_group: Mapped[str] = mapped_column(String(3), default="")
    units: Mapped[int] = mapped_column(Integer, default=0)
    # Blood only: shown to people who offer to give.
    phone: Mapped[str] = mapped_column(String(15), default="")
    photo_url: Mapped[str | None] = mapped_column(String(200))
    closed: Mapped[bool] = mapped_column(Boolean, default=False)
    # Empty while public. "reported" waits for a moderator; "removed" is final.
    hidden: Mapped[str] = mapped_column(String(10), default="")
    alerted: Mapped[int] = mapped_column(Integer, default=0)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class BoardReplyRecord(Base):
    """A private answer. Only the person who posted reads it."""

    __tablename__ = "board_replies"

    post_id: Mapped[str] = mapped_column(ForeignKey("board_posts.id", ondelete="CASCADE"), primary_key=True)
    user_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True)
    note: Mapped[str] = mapped_column(String(500), default="")
    phone: Mapped[str] = mapped_column(String(15))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class BloodDonorRecord(Base):
    """Someone who asked to hear when their blood group is needed. Never listed to others."""

    __tablename__ = "blood_donors"

    user_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True)
    blood_group: Mapped[str] = mapped_column(String(3), index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class CharityRecord(Base):
    """A home, shelter or volunteer group that collects leftover function food."""

    __tablename__ = "charities"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    owner_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), unique=True, index=True)
    name: Mapped[str] = mapped_column(String(100))
    kind: Mapped[str] = mapped_column(String(12))
    town: Mapped[str] = mapped_column(String(80))
    about: Mapped[str] = mapped_column(String(500))
    phone: Mapped[str] = mapped_column(String(15))
    status: Mapped[str] = mapped_column(String(10), default="pending", index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class FoodGiftRecord(Base):
    """Leftover food from a function, waiting for a charity."""

    __tablename__ = "food_gifts"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    donor_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), index=True)
    charity_id: Mapped[str | None] = mapped_column(ForeignKey("charities.id", ondelete="SET NULL"), index=True)
    occasion: Mapped[str] = mapped_column(String(16))
    food: Mapped[str] = mapped_column(String(300))
    people: Mapped[int] = mapped_column(Integer)
    veg: Mapped[bool] = mapped_column(Boolean)
    cooked_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    pickup_by: Mapped[datetime] = mapped_column(DateTime(timezone=True), index=True)
    town: Mapped[str] = mapped_column(String(80))
    # Shown only to the charity that accepts, and wiped when it is over.
    address: Mapped[str] = mapped_column(String(240), default="")
    phone: Mapped[str] = mapped_column(String(15), default="")
    status: Mapped[str] = mapped_column(String(10), default="open", index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class PlantedTreeRecord(Base):
    """Trees someone says they planted."""

    __tablename__ = "planted_trees"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    user_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), index=True)
    species: Mapped[str] = mapped_column(String(16))
    count: Mapped[int] = mapped_column(Integer)
    town: Mapped[str] = mapped_column(String(80))
    place: Mapped[str] = mapped_column(String(120))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, index=True)


class PlasticPledgeRecord(Base):
    """A promise to avoid throwaway plastic."""

    __tablename__ = "plastic_pledges"

    user_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class ChatMessageRecord(Base):
    """A private message between two friends."""

    __tablename__ = "chat_messages"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    sender_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), index=True)
    recipient_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), index=True)
    body: Mapped[str] = mapped_column(String(500), default="")
    lat: Mapped[float | None] = mapped_column(Float)
    lng: Mapped[float | None] = mapped_column(Float)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    read_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))


class PresenceRecord(Base):
    """Where a person is, only while they choose to show their friends."""

    __tablename__ = "presence"

    user_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True)
    lat: Mapped[float] = mapped_column(Float)
    lng: Mapped[float] = mapped_column(Float)
    going_to: Mapped[str] = mapped_column(String(60), default="", server_default="")
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class BlockRecord(Base):
    """One person has blocked another: no follows or messages between them."""

    __tablename__ = "blocks_app"

    blocker_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True)
    blocked_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True, index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class PollRecord(Base):
    __tablename__ = "polls_app"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    question: Mapped[str] = mapped_column(String(200))
    options: Mapped[list] = mapped_column(JSON)
    closes_on: Mapped[date] = mapped_column(Date, index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class PollVoteRecord(Base):
    __tablename__ = "poll_votes_app"

    poll_id: Mapped[str] = mapped_column(ForeignKey("polls_app.id", ondelete="CASCADE"), primary_key=True)
    user_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True, index=True)
    choice: Mapped[int] = mapped_column(Integer)


class JobApplicationRecord(Base):
    __tablename__ = "job_applications_app"

    job_id: Mapped[str] = mapped_column(ForeignKey("jobs_app.id", ondelete="CASCADE"), primary_key=True)
    user_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True, index=True)
    note: Mapped[str] = mapped_column(String(500), default="")
    phone: Mapped[str] = mapped_column(String(20))
    status: Mapped[str] = mapped_column(String(12), default="sent")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class PasswordResetRecord(Base):
    """A one-time code an administrator gives to someone who forgot their password."""

    __tablename__ = "password_resets_app"

    user_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True)
    code_hash: Mapped[str] = mapped_column(String(64))
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    tries: Mapped[int] = mapped_column(default=0)


class TwoFactorRecord(Base):
    """A staff member's authenticator app secret."""

    __tablename__ = "two_factor_app"

    user_id: Mapped[str] = mapped_column(ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True)
    secret: Mapped[str] = mapped_column(String(64))
    enabled: Mapped[bool] = mapped_column(Boolean, default=False)
    recovery: Mapped[list[str]] = mapped_column(JSON, default=list)
    last_step: Mapped[int] = mapped_column(Integer, default=0)
