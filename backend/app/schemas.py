from datetime import datetime
from enum import StrEnum
from pydantic import BaseModel, ConfigDict, Field, field_validator


class Badge(StrEnum):
    citizen = "citizen"
    official = "official"
    civic_reporter = "civic_reporter"
    service_provider = "service_provider"
    representative = "representative"
    creator = "creator"
    organization = "organization"
    business = "business"
    professional = "professional"
    government_employee = "government_employee"


class ComplaintStatus(StrEnum):
    submitted = "submitted"
    awaiting_review = "awaiting_review"
    verified = "verified"
    assigned = "assigned"
    in_progress = "in_progress"
    resolved = "resolved"
    closed = "closed"
    rejected = "rejected"
    duplicate = "duplicate"
    awaiting_information = "awaiting_information"
    reopened = "reopened"


class Author(BaseModel):
    id: str
    name: str
    username: str
    badge: Badge = Badge.citizen
    locality: str


class Post(BaseModel):
    id: str
    author: Author
    category: str
    body: str
    location: str | None = None
    image_url: str | None = None
    likes: int = 0
    comments: int = 0
    created_at: datetime
    official_source: str | None = None
    liked_by_viewer: bool = False
    saved_by_viewer: bool = False
    author_followed_by_viewer: bool = False


class PostCreate(BaseModel):
    body: str = Field(min_length=1, max_length=5000)
    category: str = Field(min_length=2, max_length=80)
    location: str | None = Field(default=None, max_length=120)
    image_url: str | None = Field(default=None, max_length=500)
    place_id: str | None = None
    media_ids: list[str] = Field(default_factory=list, max_length=4)


class MediaUploadRequest(BaseModel):
    original_name: str = Field(min_length=1, max_length=180)
    content_type: str = Field(min_length=3, max_length=80)
    size_bytes: int = Field(gt=0, le=50 * 1024 * 1024)
    purpose: str = Field(pattern=r"^(post|complaint)$")


class MediaUploadIntent(BaseModel):
    media_id: str
    upload_url: str
    upload_token: str
    expires_at: datetime
    max_size_bytes: int


class MediaAttachment(BaseModel):
    id: str
    content_type: str
    size_bytes: int
    status: str
    url: str


class CommentCreate(BaseModel):
    body: str = Field(min_length=1, max_length=2000)
    parent_id: str | None = None


class CommentResponse(BaseModel):
    id: str
    post_id: str
    author: Author
    body: str
    parent_id: str | None = None
    created_at: datetime


class EngagementResponse(BaseModel):
    active: bool
    count: int


class FollowResponse(BaseModel):
    following: bool


class ComplaintCreate(BaseModel):
    title: str = Field(min_length=5, max_length=140)
    category: str
    description: str = Field(min_length=10, max_length=4000)
    locality: str
    latitude: float | None = Field(default=None, ge=-90, le=90)
    longitude: float | None = Field(default=None, ge=-180, le=180)
    show_name: bool = False
    urgency: str = "normal"
    media_ids: list[str] = Field(default_factory=list, max_length=5)


class Complaint(BaseModel):
    id: str
    reference: str
    title: str
    category: str
    description: str
    locality: str
    status: ComplaintStatus
    acknowledgement: str = "community_submitted"
    department: str | None = None
    latitude: float | None = None
    longitude: float | None = None
    photo_url: str | None = None
    created_at: datetime
    updated_at: datetime


class Provider(BaseModel):
    id: str
    name: str
    category: str
    locality: str
    rating: float
    jobs_completed: int
    availability: str
    starting_price: int | None = None
    description: str = ""
    service_area: str = "Kanyakumari district"
    average_response_minutes: int | None = None
    is_available: bool = True
    is_verified: bool = False
    badge: Badge = Badge.service_provider


class BookingStatus(StrEnum):
    requested = "requested"
    confirmed = "confirmed"
    in_progress = "in_progress"
    completed = "completed"
    cancelled = "cancelled"
    declined = "declined"


class BookingCreate(BaseModel):
    provider_id: str
    service_type: str = Field(min_length=2, max_length=100)
    description: str = Field(min_length=10, max_length=2000)
    locality: str = Field(min_length=2, max_length=100)
    preferred_at: datetime | None = None


class BookingUpdate(BaseModel):
    status: BookingStatus
    quoted_price: int | None = Field(default=None, ge=0, le=1_000_000)


class ServiceBooking(BaseModel):
    id: str
    customer_id: str
    provider_id: str
    provider_name: str
    customer_name: str = ""
    worker_user_id: str | None = None
    service_type: str
    description: str
    locality: str
    preferred_at: datetime | None = None
    status: BookingStatus
    quoted_price: int | None = None
    created_at: datetime
    updated_at: datetime


class Place(BaseModel):
    id: str
    name: str
    category: str
    locality: str
    summary: str
    distance_km: float | None = None
    open_now: bool | None = None
    rating: float = Field(default=0, ge=0, le=5)
    review_count: int = 0
    price_range: str | None = None
    image_url: str | None = None
    latitude: float | None = None
    longitude: float | None = None
    address: str | None = None
    phone: str | None = None
    website: str | None = None
    hours: str | None = None
    video_url: str | None = None
    source: str = "curated"
    status: str = "approved"
    review_note: str | None = None


class PlaceReviewCreate(BaseModel):
    rating: float = Field(ge=1, le=5)
    body: str = Field(min_length=3, max_length=1000)


class PlaceReview(BaseModel):
    id: str
    place_id: str
    author: Author
    rating: float
    body: str
    created_at: datetime


class ThreadCreate(BaseModel):
    body: str = Field(min_length=1, max_length=1000)


class ThreadPost(BaseModel):
    id: str
    author: Author
    body: str
    reply_count: int
    repost_count: int
    like_count: int
    created_at: datetime


class JobListing(BaseModel):
    id: str
    title: str
    company: str
    category: str
    locality: str
    pay: str
    description: str
    is_verified: bool
    phone: str = ""
    takes_applications: bool = False


class RentalListing(BaseModel):
    id: str
    title: str
    rental_type: str
    locality: str
    price: str
    details: str
    contact_name: str
    is_verified: bool
    is_available: bool
    phone: str = ""


class LocalEvent(BaseModel):
    id: str
    title: str
    venue: str
    locality: str
    starts_at: datetime
    summary: str
    category: str
    is_verified: bool


class LocalNews(BaseModel):
    id: str
    category: str
    title: str
    summary: str
    source: str
    locality: str
    published_at: datetime
    is_verified: bool


class FmStation(BaseModel):
    id: str
    name: str
    frequency: str
    description: str
    stream_url: str | None
    is_live: bool


class Metrics(BaseModel):
    active_users: int
    open_complaints: int
    resolution_rate: float
    pending_verifications: int
    service_bookings: int
    median_response_hours: float


class RegisterRequest(BaseModel):
    username: str = Field(pattern=r"^[a-zA-Z0-9_]{3,30}$")
    full_name: str = Field(min_length=2, max_length=100)
    password: str = Field(min_length=10, max_length=128)
    locality: str = Field(min_length=2, max_length=100)


class ProfileUpdate(BaseModel):
    model_config = ConfigDict(str_strip_whitespace=True)

    full_name: str = Field(min_length=2, max_length=100)
    locality: str = Field(min_length=2, max_length=100)


class LoginRequest(BaseModel):
    username: str
    password: str
    code: str = Field(default="", max_length=20)


class RefreshRequest(BaseModel):
    refresh_token: str


class UserPublic(BaseModel):
    id: str
    username: str
    full_name: str
    roles: list[str]
    badge: Badge
    locality: str


class ProfileSummary(BaseModel):
    user: UserPublic
    posts: int
    followers: int
    following: int
    photos: int


class TokenPair(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    expires_in: int
    user: UserPublic


class ComplaintStatusUpdate(BaseModel):
    status: ComplaintStatus
    department: str | None = Field(default=None, max_length=120)
    public_note: str | None = Field(default=None, max_length=1000)


# --- Trust, safety and official communication -------------------------------

class VerificationStatus(StrEnum):
    pending = "pending"
    approved = "approved"
    rejected = "rejected"


class VerificationRequestCreate(BaseModel):
    badge: Badge
    organisation: str | None = Field(default=None, max_length=160)
    evidence_note: str = Field(min_length=20, max_length=2000)


class VerificationDecision(BaseModel):
    approve: bool
    review_note: str | None = Field(default=None, max_length=1000)


class VerificationRequest(BaseModel):
    id: str
    user_id: str
    username: str
    full_name: str
    badge: Badge
    organisation: str | None
    evidence_note: str
    status: VerificationStatus
    review_note: str | None
    created_at: datetime
    reviewed_at: datetime | None


class ReportReason(StrEnum):
    spam = "spam"
    harassment = "harassment"
    misinformation = "misinformation"
    scam = "scam"
    impersonation = "impersonation"
    inappropriate = "inappropriate"
    other = "other"


class ReportTarget(StrEnum):
    post = "post"
    comment = "comment"
    thread = "thread"
    listing = "listing"
    user = "user"
    problem = "problem"
    problem_comment = "problem_comment"


class ContentReportCreate(BaseModel):
    target_type: ReportTarget
    target_id: str = Field(min_length=1, max_length=64)
    reason: ReportReason
    detail: str | None = Field(default=None, max_length=1000)


class ReportDecision(BaseModel):
    action_taken: bool
    review_note: str | None = Field(default=None, max_length=1000)


class ContentReport(BaseModel):
    id: str
    target_type: ReportTarget
    target_id: str
    reason: ReportReason
    detail: str | None
    status: str
    review_note: str | None
    created_at: datetime
    reviewed_at: datetime | None


class AnnouncementSeverity(StrEnum):
    info = "info"
    advisory = "advisory"
    emergency = "emergency"


class AnnouncementCreate(BaseModel):
    title: str = Field(min_length=4, max_length=140)
    body: str = Field(min_length=10, max_length=4000)
    severity: AnnouncementSeverity = AnnouncementSeverity.info
    locality: str | None = Field(default=None, max_length=120)
    expires_in_hours: int | None = Field(default=None, ge=1, le=24 * 90)


class Announcement(BaseModel):
    id: str
    title: str
    body: str
    severity: AnnouncementSeverity
    locality: str | None
    author_name: str
    author_badge: Badge
    created_at: datetime
    expires_at: datetime | None


class AuditEntry(BaseModel):
    id: int
    actor_id: str
    actor_username: str | None
    action: str
    target_type: str
    target_id: str
    detail: dict
    created_at: datetime


class PlaceSubmission(BaseModel):
    name: str = Field(min_length=2, max_length=140)
    category: str
    locality: str = Field(min_length=2, max_length=100)
    summary: str = Field(min_length=10, max_length=600)
    latitude: float = Field(ge=7.95, le=8.65)
    longitude: float = Field(ge=77.0, le=77.7)
    address: str | None = Field(default=None, max_length=200)
    phone: str | None = Field(default=None, pattern=r"^[0-9+()\-\s]{6,25}$")
    website: str | None = Field(default=None, max_length=300)
    hours: str | None = Field(default=None, max_length=200)
    video_url: str | None = Field(default=None, max_length=500)

    @field_validator("website", "video_url")
    @classmethod
    def _https_only(cls, value: str | None) -> str | None:
        if value is None or value == "":
            return None
        if not value.startswith("https://") or " " in value:
            raise ValueError("Links must start with https://")
        return value


class PlaceDecision(BaseModel):
    approve: bool
    review_note: str | None = Field(default=None, max_length=500)


class CategoryCount(BaseModel):
    category: str
    count: int
