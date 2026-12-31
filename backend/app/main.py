from contextlib import asynccontextmanager
from typing import Annotated
from fastapi import Body, Depends, FastAPI, File, Form, HTTPException, Query, Request, Response, UploadFile, status
from fastapi.responses import FileResponse
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy.orm import Session
from .schemas import BookingCreate, BookingUpdate, CommentCreate, CommentResponse, Complaint, ComplaintCreate, ComplaintStatusUpdate, EngagementResponse, FmStation, FollowResponse, JobListing, LocalEvent, LocalNews, LoginRequest, MediaAttachment, MediaUploadIntent, MediaUploadRequest, Metrics, Place, PlaceReview, PlaceReviewCreate, Post, PostCreate, Provider, RefreshRequest, RegisterRequest, RentalListing, ServiceBooking, ThreadCreate, ThreadPost, TokenPair, UserPublic
from .security import secure_accounts, authenticate, get_current_user, get_optional_user, issue_tokens, public_user, register, require_permission, rotate_refresh
from .db import get_session, initialize_database, session_factory
from .repositories import CommunityRepository, ComplaintRepository, ContentRepository, PlaceRepository, ServiceRepository
from .media_service import create_intent, finalize_upload, media_path
from .models import MediaRecord, UserRecord
from .ratelimit import problem_limiter, spot_photo_limiter, city_person_limiter, place_submission_limiter, login_limiter, refresh_limiter, register_limiter, report_limiter, verification_limiter
from .schemas import Announcement, AnnouncementCreate, AuditEntry, ContentReport, ContentReportCreate, ReportDecision, VerificationDecision, VerificationRequest, VerificationRequestCreate
from .trust import TrustRepository, add_audit
from .import_osm import import_places
from .oauth import router as oauth_router
from .salons import router as salons_router, seed_salons
from .alerts import WORDS, broadcast, follow_alert, notify, router as alerts_router
from .account import router as account_router
from .board import purge as purge_board, router as board_router
from .green import router as green_router
from .social import router as social_router
from .chat import router as chat_router
from .workers import router as workers_router
from .food_share import purge as purge_food, router as food_router
from .dams import router as dams_router
from .events import router as events_router, seed_events
from .blocks import blocked_between, router as blocks_router
from .listings import router as listings_router
from .polls import router as polls_router
from .reset import router as reset_router
from .twofactor import check_second_step, switch_off_for_admin
from .twofactor import router as twofactor_router
from .problems import no_phone_number, router as problems_router
from .vault import router as vault_router
from .city import CityPerson, CityPersonSubmit, CityRepository
from .places_catalog import CATEGORIES
from .spot_photos import MAX_UPLOAD_BYTES, PhotoDecision, SpotPhoto, SpotPhotoRepository
from .schemas import ProfileSummary, ProfileUpdate, CategoryCount, PlaceDecision, PlaceSubmission


@asynccontextmanager
async def lifespan(_: FastAPI):
    initialize_database()
    with session_factory() as session:
        secure_accounts(session)
        switch_off_for_admin(session)
        seed_salons(session)
        seed_events(session)
        purge_board(session)
        purge_food(session)
    yield

app = FastAPI(title="Namma Kumari API", version="0.2.0", description="Community, civic and local services platform for Kanyakumari.", lifespan=lifespan)
app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "http://localhost:5173",
        "https://nanjil.earth",
        "https://www.nanjil.earth",
        "https://admin.nanjil.earth",
        "https://namma-kumari-admin-2kf8.onrender.com",
        "https://namma-kumari-web-2kf8.onrender.com",
    ],
    allow_origin_regex=r"^http://(localhost|127\.0\.0\.1):\d+$",
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


app.include_router(oauth_router)
app.include_router(vault_router)
app.include_router(dams_router)
app.include_router(salons_router)
app.include_router(alerts_router)
app.include_router(problems_router)
app.include_router(events_router)
app.include_router(blocks_router)
app.include_router(listings_router)
app.include_router(polls_router)
app.include_router(reset_router)
app.include_router(twofactor_router)
app.include_router(board_router)
app.include_router(food_router)
app.include_router(green_router)
app.include_router(account_router)


def _error(code: int, key: str, message: str) -> HTTPException:
    return HTTPException(status_code=code, detail={"code": key, "message": message})


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.post("/api/v1/auth/register", response_model=TokenPair, status_code=status.HTTP_201_CREATED, dependencies=[Depends(register_limiter)])
def register_user(payload: RegisterRequest, session: Annotated[Session, Depends(get_session)]) -> TokenPair:
    user = register(session, payload.username, payload.full_name, payload.password, payload.locality)
    access, refresh, expires_in = issue_tokens(session, user)
    return TokenPair(access_token=access, refresh_token=refresh, expires_in=expires_in, user=public_user(user))


@app.post("/api/v1/auth/login", response_model=TokenPair, dependencies=[Depends(login_limiter)])
def login(payload: LoginRequest, session: Annotated[Session, Depends(get_session)]) -> TokenPair:
    user = authenticate(session, payload.username, payload.password)
    if not user:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail={"code": "invalid_credentials", "message": "Username or password is incorrect."})
    check_second_step(session, user["id"], payload.code)
    access, refresh, expires_in = issue_tokens(session, user)
    return TokenPair(access_token=access, refresh_token=refresh, expires_in=expires_in, user=public_user(user))


@app.post("/api/v1/auth/refresh", response_model=TokenPair, dependencies=[Depends(refresh_limiter)])
def refresh(payload: RefreshRequest, session: Annotated[Session, Depends(get_session)]) -> TokenPair:
    user, access, refresh_token, expires_in = rotate_refresh(session, payload.refresh_token)
    return TokenPair(access_token=access, refresh_token=refresh_token, expires_in=expires_in, user=public_user(user))


@app.get("/api/v1/users/me", response_model=UserPublic)
def me(user: Annotated[dict, Depends(get_current_user)]) -> UserPublic:
    return public_user(user)


@app.patch("/api/v1/users/me", response_model=UserPublic)
def update_me(payload: ProfileUpdate, user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> UserPublic:
    record = session.get(UserRecord, user["id"])
    record.full_name, record.locality = payload.full_name, payload.locality
    session.commit()
    return public_user({**user, "full_name": record.full_name, "locality": record.locality})


@app.get("/api/v1/users/me/profile", response_model=ProfileSummary)
def my_profile(user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> ProfileSummary:
    return ProfileSummary(user=public_user(user), **CommunityRepository(session).profile_counts(user["id"]))


@app.get("/api/v1/users/me/posts", response_model=list[Post])
def my_posts(user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)], saved: bool = False) -> list[Post]:
    return CommunityRepository(session).own_posts(user["id"], saved)


app.include_router(social_router)
app.include_router(chat_router)
app.include_router(workers_router)


@app.get("/api/v1/feed", response_model=list[Post])
def get_feed(session: Annotated[Session, Depends(get_session)], viewer: Annotated[dict | None, Depends(get_optional_user)], tab: str = "for_you", limit: int = Query(20, ge=1, le=100)) -> list[Post]:
    return CommunityRepository(session).list_posts(tab, limit, viewer["id"] if viewer else None)


@app.post("/api/v1/posts", response_model=Post, status_code=status.HTTP_201_CREATED)
def create_post(payload: PostCreate, user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> Post:
    try:
        return CommunityRepository(session).create_post(user["id"], payload)
    except ValueError:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail={"code": "media_not_attachable", "message": "One or more attachments are unavailable or do not belong to this post."}) from None


@app.post("/api/v1/media/intents", response_model=MediaUploadIntent, status_code=status.HTTP_201_CREATED)
def prepare_media_upload(payload: MediaUploadRequest, user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> MediaUploadIntent:
    try:
        return create_intent(session, user["id"], payload)
    except ValueError as error:
        message = "This file type is not supported." if str(error) == "unsupported_media_type" else "This file is larger than the allowed upload limit."
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail={"code": str(error), "message": message}) from None


@app.put("/api/v1/media/{media_id}/content", response_model=MediaAttachment)
async def upload_media_content(media_id: str, token: str, request: Request, session: Annotated[Session, Depends(get_session)]) -> MediaAttachment:
    data = bytearray()
    async for chunk in request.stream():
        data.extend(chunk)
        if len(data) > 50 * 1024 * 1024:
            raise HTTPException(status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE, detail={"code": "media_too_large", "message": "The upload exceeds the 50 MB limit."})
    try:
        record = finalize_upload(session, media_id, token, bytes(data))
    except KeyError:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail={"code": "media_not_found", "message": "Upload was not found."}) from None
    except ValueError as error:
        code = str(error)
        status_code = status.HTTP_401_UNAUTHORIZED if "token" in code else status.HTTP_422_UNPROCESSABLE_ENTITY
        raise HTTPException(status_code=status_code, detail={"code": code, "message": "The attachment failed security validation."}) from None
    return MediaAttachment(id=record.id, content_type=record.content_type, size_bytes=record.size_bytes or 0, status=record.status, url=f"/api/v1/media/{record.id}")


@app.get("/api/v1/media/{media_id}")
def get_media(media_id: str, session: Annotated[Session, Depends(get_session)]):
    record = session.get(MediaRecord, media_id)
    if not record:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail={"code": "media_not_found", "message": "Attachment was not found."})
    try:
        path = media_path(record)
    except ValueError:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail={"code": "media_unavailable", "message": "Attachment is not available."}) from None
    return FileResponse(path, media_type=record.content_type, filename=record.original_name)


@app.get("/api/v1/posts/{post_id}/comments", response_model=list[CommentResponse])
def list_post_comments(post_id: str, session: Annotated[Session, Depends(get_session)]) -> list[CommentResponse]:
    return CommunityRepository(session).list_comments(post_id)


@app.post("/api/v1/posts/{post_id}/comments", response_model=CommentResponse, status_code=status.HTTP_201_CREATED)
def add_post_comment(post_id: str, payload: CommentCreate, user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> CommentResponse:
    try:
        return CommunityRepository(session).add_comment(post_id, user["id"], payload)
    except KeyError:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail={"code": "post_or_parent_not_found", "message": "Post or parent comment was not found."}) from None


@app.post("/api/v1/posts/{post_id}/like", response_model=EngagementResponse)
def toggle_post_like(post_id: str, user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> EngagementResponse:
    try:
        return CommunityRepository(session).toggle_like(post_id, user["id"])
    except KeyError:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail={"code": "post_not_found", "message": "Post was not found."}) from None


@app.post("/api/v1/posts/{post_id}/save", response_model=EngagementResponse)
def toggle_post_save(post_id: str, user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> EngagementResponse:
    try:
        return CommunityRepository(session).toggle_save(post_id, user["id"])
    except KeyError:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail={"code": "post_not_found", "message": "Post was not found."}) from None


@app.post("/api/v1/users/{user_id}/follow", response_model=FollowResponse)
def toggle_user_follow(user_id: str, user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> FollowResponse:
    if blocked_between(session, user["id"], user_id):
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail={"code": "blocked", "message": "You can't follow this person."})
    try:
        result = CommunityRepository(session).toggle_follow(user["id"], user_id)
        if result.following:
            follow_alert(session, user, user_id)
        return result
    except KeyError:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail={"code": "user_not_found", "message": "User was not found."}) from None
    except ValueError:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail={"code": "cannot_follow_self", "message": "You cannot follow your own account."}) from None


@app.get("/api/v1/complaints", response_model=list[Complaint])
def list_complaints(session: Annotated[Session, Depends(get_session)], status_filter: str | None = None) -> list[Complaint]:
    return ComplaintRepository(session).list(status_filter)


@app.post("/api/v1/complaints", response_model=Complaint, status_code=status.HTTP_201_CREATED, dependencies=[Depends(problem_limiter)])
def submit_complaint(payload: ComplaintCreate, user: Annotated[dict, Depends(require_permission("complaint:create"))], session: Annotated[Session, Depends(get_session)]) -> Complaint:
    try:
        no_phone_number(f"{payload.title} {payload.description}")
        return ComplaintRepository(session).create(payload, user["id"])
    except ValueError:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail={"code": "media_not_attachable", "message": "One or more report attachments are unavailable."}) from None


@app.get("/api/v1/complaints/mine", response_model=list[Complaint])
def my_complaints(user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> list[Complaint]:
    return ComplaintRepository(session).mine(user["id"])


@app.get("/api/v1/complaints/{complaint_id}", response_model=Complaint)
def get_complaint(complaint_id: str, session: Annotated[Session, Depends(get_session)]) -> Complaint:
    complaint = ComplaintRepository(session).get(complaint_id)
    if not complaint:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail={"code": "complaint_not_found", "message": "Complaint was not found."})
    return complaint


@app.patch("/api/v1/complaints/{complaint_id}/status", response_model=Complaint)
def change_complaint_status(complaint_id: str, payload: ComplaintStatusUpdate, user: Annotated[dict, Depends(require_permission("complaint:manage"))], session: Annotated[Session, Depends(get_session)]) -> Complaint:
    try:
        return ComplaintRepository(session).update_status(complaint_id, payload.status, user["id"], payload.department, payload.public_note)
    except KeyError:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail={"code": "complaint_not_found", "message": "Complaint was not found."}) from None
    except ValueError:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail={"code": "invalid_status_transition", "message": "That complaint status change is not allowed."}) from None


@app.get("/api/v1/services/providers", response_model=list[Provider])
def list_providers(session: Annotated[Session, Depends(get_session)], category: str | None = None, locality: str | None = None) -> list[Provider]:
    return ServiceRepository(session).list_providers(category, locality)


@app.post("/api/v1/bookings", response_model=ServiceBooking, status_code=status.HTTP_201_CREATED)
def create_booking(payload: BookingCreate, user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> ServiceBooking:
    try:
        booking = ServiceRepository(session).create_booking(user["id"], payload)
        notify(session, [booking.worker_user_id], "job_new", what=booking.service_type, place=booking.locality)
        return booking
    except KeyError:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail={"code": "provider_not_found", "message": "Service provider was not found."}) from None
    except ValueError:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail={"code": "provider_unavailable", "message": "This provider is not accepting bookings right now."}) from None


@app.get("/api/v1/bookings", response_model=list[ServiceBooking])
def list_bookings(user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> list[ServiceBooking]:
    return ServiceRepository(session).list_bookings(user["id"], user.get("roles", []))


@app.patch("/api/v1/bookings/{booking_id}", response_model=ServiceBooking)
def update_booking(booking_id: str, payload: BookingUpdate, user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> ServiceBooking:
    try:
        booking = ServiceRepository(session).update_booking(booking_id, user["id"], user.get("roles", []), payload)
        by_customer = booking.customer_id == user["id"]
        code = f"job_{booking.status.value}"
        if code in WORDS:
            notify(session, [booking.worker_user_id if by_customer else booking.customer_id], code,
                   what=booking.service_type, place=booking.customer_name if by_customer else booking.provider_name)
        return booking
    except KeyError:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail={"code": "booking_not_found", "message": "Booking was not found."}) from None
    except PermissionError:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail={"code": "booking_forbidden", "message": "You cannot make that booking change."}) from None
    except ValueError:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail={"code": "invalid_booking_transition", "message": "That booking status change is not allowed."}) from None


@app.get("/api/v1/places", response_model=list[Place])
def list_places(
    session: Annotated[Session, Depends(get_session)],
    category: str | None = None,
    q: str | None = Query(None, max_length=80),
    lat: float | None = Query(None, ge=-90, le=90),
    lng: float | None = Query(None, ge=-180, le=180),
    radius_km: float | None = Query(None, gt=0, le=100),
    limit: int = Query(1000, ge=1, le=2000),
) -> list[Place]:
    return PlaceRepository(session).list(category, q, lat, lng, radius_km, limit)


@app.get("/api/v1/places/categories", response_model=list[CategoryCount])
def place_categories(session: Annotated[Session, Depends(get_session)]) -> list[CategoryCount]:
    return PlaceRepository(session).category_counts()


@app.post("/api/v1/places/submissions", response_model=Place, status_code=status.HTTP_201_CREATED, dependencies=[Depends(place_submission_limiter)])
def submit_place(payload: PlaceSubmission, user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> Place:
    try:
        return PlaceRepository(session).submit(user["id"], payload)
    except ValueError as error:
        messages = {
            "invalid_category": "Choose one of: " + ", ".join(CATEGORIES) + ".",
            "too_many_pending": "You already have 10 places awaiting review.",
            "duplicate_place": "A place with this name already exists at this spot.",
        }
        code = status.HTTP_422_UNPROCESSABLE_ENTITY if str(error) == "invalid_category" else status.HTTP_409_CONFLICT
        raise _error(code, str(error), messages.get(str(error), "Place cannot be submitted.")) from None


@app.get("/api/v1/places/submissions/mine", response_model=list[Place])
def my_place_submissions(user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> list[Place]:
    return PlaceRepository(session).my_submissions(user["id"])


@app.post("/api/v1/admin/places/import")
def import_osm_places(request: Request, user: Annotated[dict, Depends(require_permission("verification:manage"))], session: Annotated[Session, Depends(get_session)], data: Annotated[dict, Body()]) -> dict:
    """Import an OpenStreetMap Overpass JSON file (see app/import_osm.py)."""
    if int(request.headers.get("content-length", "0") or 0) > 30_000_000:
        raise _error(status.HTTP_413_REQUEST_ENTITY_TOO_LARGE, "import_too_large", "The import file is larger than 30 MB.")
    if not isinstance(data.get("elements"), list):
        raise _error(status.HTTP_422_UNPROCESSABLE_ENTITY, "invalid_import", "Expected Overpass JSON with an 'elements' list.")
    result = import_places(session, data)
    add_audit(session, user["id"], "places.imported", "places", "osm", result)
    session.commit()
    return result


@app.get("/api/v1/admin/places/pending", response_model=list[Place])
def pending_places(_: Annotated[dict, Depends(require_permission("moderation:manage"))], session: Annotated[Session, Depends(get_session)]) -> list[Place]:
    return PlaceRepository(session).pending()


@app.post("/api/v1/admin/places/{place_id}/decision", response_model=Place)
def decide_place(place_id: str, payload: PlaceDecision, user: Annotated[dict, Depends(require_permission("moderation:manage"))], session: Annotated[Session, Depends(get_session)]) -> Place:
    try:
        return PlaceRepository(session).decide(place_id, user["id"], payload.approve, payload.review_note)
    except KeyError:
        raise _error(status.HTTP_404_NOT_FOUND, "place_not_found", "Place was not found.") from None
    except ValueError as error:
        messages = {"already_decided": "This place has already been reviewed.", "reason_required": "A reason is required when rejecting a place."}
        raise _error(status.HTTP_409_CONFLICT, str(error), messages.get(str(error), "Decision cannot be recorded.")) from None


@app.get("/api/v1/city/people", response_model=list[CityPerson])
def city_people(session: Annotated[Session, Depends(get_session)]) -> list[CityPerson]:
    return CityRepository(session).approved()


@app.get("/api/v1/city/people/mine", response_model=CityPerson | None)
def my_city_pin(user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> CityPerson | None:
    return CityRepository(session).mine(user["id"])


@app.put("/api/v1/city/people/mine", response_model=CityPerson, dependencies=[Depends(city_person_limiter)])
def put_city_pin(payload: CityPersonSubmit, user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> CityPerson:
    try:
        return CityRepository(session).upsert(user, payload)
    except ValueError:
        raise _error(status.HTTP_422_UNPROCESSABLE_ENTITY, "invalid_town", "Choose one of the listed towns.") from None


@app.delete("/api/v1/city/people/mine", status_code=status.HTTP_204_NO_CONTENT)
def delete_city_pin(user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> None:
    CityRepository(session).delete(user["id"])


@app.get("/api/v1/admin/city/people/pending", response_model=list[CityPerson])
def pending_city_people(_: Annotated[dict, Depends(require_permission("moderation:manage"))], session: Annotated[Session, Depends(get_session)]) -> list[CityPerson]:
    return CityRepository(session).pending()


@app.post("/api/v1/admin/city/people/{person_id}/decision", response_model=CityPerson)
def decide_city_person(person_id: str, payload: PlaceDecision, user: Annotated[dict, Depends(require_permission("moderation:manage"))], session: Annotated[Session, Depends(get_session)]) -> CityPerson:
    try:
        return CityRepository(session).decide(person_id, user["id"], payload.approve, payload.review_note)
    except KeyError:
        raise _error(status.HTTP_404_NOT_FOUND, "person_not_found", "Person was not found.") from None
    except ValueError as error:
        messages = {"already_decided": "This profile has already been reviewed.", "reason_required": "A reason is required when rejecting a profile."}
        raise _error(status.HTTP_409_CONFLICT, str(error), messages.get(str(error), "Decision cannot be recorded.")) from None


PHOTO_ERRORS = {
    "invalid_spot": "Choose one of the listed places.",
    "already_has_photo": "This already has a photo.",
    "invalid_image": "Use a JPG, PNG or WebP photo.",
    "image_too_large": "This photo has too many pixels. Choose a smaller one.",
    "image_too_small": "This photo is too small. Choose one at least 400 pixels wide and tall.",
    "too_many_pending": "You already have 10 photos waiting for review. Try again after they are reviewed.",
    "storage_full": "Photo sharing is paused because storage is full.",
    "already_decided": "This photo has already been reviewed.",
    "reason_required": "A reason is required when rejecting a photo.",
}


def _photo_bytes(repo: SpotPhotoRepository, photo_id: str, size: str, public: bool) -> Response:
    try:
        record = repo.get(photo_id)
    except KeyError:
        record = None
    if record is None or record.status == "rejected" or (public and record.status != "approved"):
        raise _error(status.HTTP_404_NOT_FOUND, "photo_not_found", "Photo was not found.")
    # Short public caching so that a taken-down photo disappears quickly.
    return Response(
        content=record.thumb if size == "thumb" else record.image, media_type="image/jpeg",
        headers={"Cache-Control": "public, max-age=600" if public else "private, no-store", "X-Content-Type-Options": "nosniff"})


@app.get("/api/v1/spot-photos", response_model=list[SpotPhoto])
def spot_photos(session: Annotated[Session, Depends(get_session)], spot_id: str | None = None, limit: Annotated[int, Query(ge=1, le=60)] = 24) -> list[SpotPhoto]:
    return SpotPhotoRepository(session).approved(spot_id, limit)


@app.post("/api/v1/spot-photos", response_model=SpotPhoto, status_code=status.HTTP_201_CREATED, dependencies=[Depends(spot_photo_limiter)])
def add_spot_photo(
    user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)],
    spot_id: Annotated[str, Form(max_length=60)], photo: Annotated[UploadFile, File()],
    own_photo: Annotated[bool, Form()], caption: Annotated[str, Form(max_length=200)] = "",
) -> SpotPhoto:
    if not own_photo:
        raise _error(status.HTTP_422_UNPROCESSABLE_ENTITY, "permission_required", "Confirm that you took this photo.")
    data = photo.file.read(MAX_UPLOAD_BYTES + 1)
    if len(data) > MAX_UPLOAD_BYTES:
        raise _error(status.HTTP_413_REQUEST_ENTITY_TOO_LARGE, "media_too_large", "Choose a photo under 12 MB.")
    try:
        return SpotPhotoRepository(session).add(user, spot_id, caption, data)
    except ValueError as error:
        raise _error(status.HTTP_422_UNPROCESSABLE_ENTITY, str(error), PHOTO_ERRORS.get(str(error), "This photo cannot be used.")) from None


@app.get("/api/v1/spot-photos/mine", response_model=list[SpotPhoto])
def my_spot_photos(user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> list[SpotPhoto]:
    return SpotPhotoRepository(session).mine(user["id"])


@app.get("/api/v1/spot-photos/{photo_id}/image")
def spot_photo_image(photo_id: str, session: Annotated[Session, Depends(get_session)], size: str = "full") -> Response:
    return _photo_bytes(SpotPhotoRepository(session), photo_id, size, public=True)


@app.delete("/api/v1/spot-photos/{photo_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_spot_photo(photo_id: str, user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> None:
    try:
        SpotPhotoRepository(session).delete(photo_id, user["id"])
    except KeyError:
        raise _error(status.HTTP_404_NOT_FOUND, "photo_not_found", "Photo was not found.") from None


@app.get("/api/v1/admin/spot-photos/pending", response_model=list[SpotPhoto])
def pending_spot_photos(_: Annotated[dict, Depends(require_permission("moderation:manage"))], session: Annotated[Session, Depends(get_session)]) -> list[SpotPhoto]:
    return SpotPhotoRepository(session).pending()


@app.get("/api/v1/admin/spot-photos/{photo_id}/image")
def review_spot_photo_image(photo_id: str, _: Annotated[dict, Depends(require_permission("moderation:manage"))], session: Annotated[Session, Depends(get_session)], size: str = "full") -> Response:
    return _photo_bytes(SpotPhotoRepository(session), photo_id, size, public=False)


@app.post("/api/v1/admin/spot-photos/{photo_id}/decision", response_model=SpotPhoto)
def decide_spot_photo(photo_id: str, payload: PhotoDecision, user: Annotated[dict, Depends(require_permission("moderation:manage"))], session: Annotated[Session, Depends(get_session)]) -> SpotPhoto:
    try:
        return SpotPhotoRepository(session).decide(photo_id, user["id"], payload.approve, payload.review_note)
    except KeyError:
        raise _error(status.HTTP_404_NOT_FOUND, "photo_not_found", "Photo was not found.") from None
    except ValueError as error:
        raise _error(status.HTTP_409_CONFLICT, str(error), PHOTO_ERRORS.get(str(error), "Decision cannot be recorded.")) from None


@app.get("/api/v1/places/{place_id}", response_model=Place)
def get_place(place_id: str, session: Annotated[Session, Depends(get_session)]) -> Place:
    try:
        return PlaceRepository(session).get(place_id)
    except KeyError:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail={"code": "place_not_found", "message": "Place was not found."}) from None


@app.get("/api/v1/places/{place_id}/posts", response_model=list[Post])
def list_place_posts(place_id: str, session: Annotated[Session, Depends(get_session)]) -> list[Post]:
    try:
        place = PlaceRepository(session).get_record(place_id)
    except KeyError:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail={"code": "place_not_found", "message": "Place was not found."}) from None
    return CommunityRepository(session).list_place_posts(place)


@app.get("/api/v1/places/{place_id}/reviews", response_model=list[PlaceReview])
def list_place_reviews(place_id: str, session: Annotated[Session, Depends(get_session)]) -> list[PlaceReview]:
    try:
        return PlaceRepository(session).list_reviews(place_id)
    except KeyError:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail={"code": "place_not_found", "message": "Place was not found."}) from None


@app.post("/api/v1/places/{place_id}/reviews", response_model=PlaceReview, status_code=status.HTTP_201_CREATED)
def create_place_review(place_id: str, payload: PlaceReviewCreate, user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> PlaceReview:
    try:
        return PlaceRepository(session).add_review(place_id, user["id"], payload)
    except KeyError:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail={"code": "place_not_found", "message": "Place was not found."}) from None


@app.get("/api/v1/threads", response_model=list[ThreadPost])
def list_threads(session: Annotated[Session, Depends(get_session)], limit: int = Query(50, ge=1, le=100)) -> list[ThreadPost]:
    return ContentRepository(session).list_threads(limit)


@app.post("/api/v1/threads", response_model=ThreadPost, status_code=status.HTTP_201_CREATED)
def create_thread(payload: ThreadCreate, user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> ThreadPost:
    return ContentRepository(session).create_thread(user["id"], payload)


@app.get("/api/v1/work", response_model=list[JobListing])
def list_work(session: Annotated[Session, Depends(get_session)], locality: str | None = "Nagercoil") -> list[JobListing]:
    return ContentRepository(session).list_jobs(locality)


@app.get("/api/v1/rentals", response_model=list[RentalListing])
def list_rentals(session: Annotated[Session, Depends(get_session)], rental_type: str | None = None) -> list[RentalListing]:
    return ContentRepository(session).list_rentals(rental_type)


@app.get("/api/v1/events", response_model=list[LocalEvent])
def list_events(session: Annotated[Session, Depends(get_session)]) -> list[LocalEvent]:
    return ContentRepository(session).list_events()


@app.get("/api/v1/news", response_model=list[LocalNews])
def list_news(session: Annotated[Session, Depends(get_session)], limit: int = Query(30, ge=1, le=100)) -> list[LocalNews]:
    return ContentRepository(session).list_news(limit)


@app.get("/api/v1/fm/stations", response_model=list[FmStation])
def list_fm_stations(session: Annotated[Session, Depends(get_session)]) -> list[FmStation]:
    return ContentRepository(session).list_fm_stations()


@app.get("/api/v1/admin/metrics", response_model=Metrics)
def admin_metrics(_: Annotated[dict, Depends(require_permission("complaint:manage"))], session: Annotated[Session, Depends(get_session)]) -> Metrics:
    return TrustRepository(session).metrics()


@app.get("/api/v1/announcements", response_model=list[Announcement])
def list_announcements(session: Annotated[Session, Depends(get_session)], locality: str | None = None, limit: int = Query(30, ge=1, le=100)) -> list[Announcement]:
    return TrustRepository(session).list_announcements(locality, limit)


@app.post("/api/v1/announcements", response_model=Announcement, status_code=status.HTTP_201_CREATED)
def publish_announcement(payload: AnnouncementCreate, user: Annotated[dict, Depends(require_permission("announcement:create"))], session: Annotated[Session, Depends(get_session)]) -> Announcement:
    record = TrustRepository(session).create_announcement(user["id"], payload)
    broadcast(session, record.title, record.body)
    return record


@app.delete("/api/v1/announcements/{announcement_id}", status_code=status.HTTP_204_NO_CONTENT)
def remove_announcement(announcement_id: str, user: Annotated[dict, Depends(require_permission("announcement:create"))], session: Annotated[Session, Depends(get_session)]) -> None:
    try:
        TrustRepository(session).end_announcement(announcement_id, user)
    except KeyError:
        raise _error(status.HTTP_404_NOT_FOUND, "announcement_not_found", "That announcement was not found.") from None
    except PermissionError:
        raise _error(status.HTTP_403_FORBIDDEN, "not_yours", "Only the person who published it can remove it.") from None


@app.post("/api/v1/verification/requests", response_model=VerificationRequest, status_code=status.HTTP_201_CREATED, dependencies=[Depends(verification_limiter)])
def request_verification(payload: VerificationRequestCreate, user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> VerificationRequest:
    try:
        return TrustRepository(session).request_verification(user["id"], payload)
    except ValueError as error:
        messages = {
            "not_requestable": "That badge cannot be requested.",
            "already_verified": "Your account already has that badge.",
            "already_pending": "You already have a verification request awaiting review.",
        }
        raise _error(status.HTTP_409_CONFLICT, str(error), messages.get(str(error), "Request cannot be submitted.")) from None


@app.get("/api/v1/verification/requests/mine", response_model=list[VerificationRequest])
def my_verification_requests(user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> list[VerificationRequest]:
    return TrustRepository(session).my_verifications(user["id"])


@app.get("/api/v1/admin/verification/requests", response_model=list[VerificationRequest])
def list_verification_requests(_: Annotated[dict, Depends(require_permission("verification:manage"))], session: Annotated[Session, Depends(get_session)], status_filter: str | None = "pending") -> list[VerificationRequest]:
    return TrustRepository(session).list_verifications(status_filter)


@app.post("/api/v1/admin/verification/requests/{request_id}/decision", response_model=VerificationRequest)
def decide_verification(request_id: str, payload: VerificationDecision, user: Annotated[dict, Depends(require_permission("verification:manage"))], session: Annotated[Session, Depends(get_session)]) -> VerificationRequest:
    try:
        return TrustRepository(session).decide_verification(request_id, user["id"], payload.approve, payload.review_note)
    except KeyError:
        raise _error(status.HTTP_404_NOT_FOUND, "request_not_found", "Verification request was not found.") from None
    except PermissionError:
        raise _error(status.HTTP_403_FORBIDDEN, "self_review", "You cannot review your own verification request.") from None
    except ValueError as error:
        messages = {"already_decided": "This request has already been reviewed.", "reason_required": "A reason is required when rejecting a request."}
        raise _error(status.HTTP_409_CONFLICT, str(error), messages.get(str(error), "Decision cannot be recorded.")) from None


@app.post("/api/v1/reports", response_model=ContentReport, status_code=status.HTTP_201_CREATED, dependencies=[Depends(report_limiter)])
def report_content(payload: ContentReportCreate, user: Annotated[dict, Depends(get_current_user)], session: Annotated[Session, Depends(get_session)]) -> ContentReport:
    try:
        return TrustRepository(session).create_report(user["id"], payload)
    except KeyError:
        raise _error(status.HTTP_404_NOT_FOUND, "target_not_found", "The reported item no longer exists.") from None
    except ValueError as error:
        messages = {"duplicate": "You have already reported this item.", "self_report": "You cannot report your own account."}
        raise _error(status.HTTP_409_CONFLICT, str(error), messages.get(str(error), "Report cannot be submitted.")) from None


@app.get("/api/v1/admin/reports", response_model=list[ContentReport])
def list_reports(_: Annotated[dict, Depends(require_permission("moderation:manage"))], session: Annotated[Session, Depends(get_session)], status_filter: str | None = "open") -> list[ContentReport]:
    return TrustRepository(session).list_reports(status_filter)


@app.post("/api/v1/admin/reports/{report_id}/decision", response_model=ContentReport)
def decide_report(report_id: str, payload: ReportDecision, user: Annotated[dict, Depends(require_permission("moderation:manage"))], session: Annotated[Session, Depends(get_session)]) -> ContentReport:
    try:
        return TrustRepository(session).decide_report(report_id, user["id"], payload.action_taken, payload.review_note)
    except KeyError:
        raise _error(status.HTTP_404_NOT_FOUND, "report_not_found", "Report was not found.") from None
    except ValueError:
        raise _error(status.HTTP_409_CONFLICT, "already_decided", "This report has already been reviewed.") from None


@app.get("/api/v1/admin/audit-log", response_model=list[AuditEntry])
def audit_log(_: Annotated[dict, Depends(require_permission("audit:read"))], session: Annotated[Session, Depends(get_session)], limit: int = Query(100, ge=1, le=500)) -> list[AuditEntry]:
    return TrustRepository(session).list_audit(limit)
