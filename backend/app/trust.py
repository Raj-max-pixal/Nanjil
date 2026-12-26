"""Verification, moderation, announcements, audit trail and live metrics."""

from datetime import UTC, datetime, timedelta
from statistics import median
from uuid import uuid4

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from .models import (
    AnnouncementRecord,
    AuditLogRecord,
    CommentRecord,
    ComplaintHistoryRecord,
    ComplaintRecord,
    ContentReportRecord,
    JobRecord,
    PostRecord,
    ProblemCommentRecord,
    RentalRecord,
    ServiceBookingRecord,
    ThreadRecord,
    UserRecord,
    VerificationRequestRecord,
)
from .schemas import (
    Announcement,
    AnnouncementCreate,
    AuditEntry,
    Badge,
    ContentReport,
    ContentReportCreate,
    Metrics,
    VerificationRequest,
    VerificationRequestCreate,
)

# Only this badge grants operational power (complaint management, announcements).
# Every other badge is an identity marker with no extra permissions.
BADGE_ROLE = {Badge.official: "official"}
CLOSED_COMPLAINTS = {"resolved", "closed", "rejected", "duplicate"}


def aware(value: datetime | None) -> datetime | None:
    if value is not None and value.tzinfo is None:
        return value.replace(tzinfo=UTC)
    return value


def add_audit(session: Session, actor_id: str, action: str, target_type: str, target_id: str, detail: dict | None = None) -> None:
    """Stage an audit row in the caller's transaction (no commit)."""
    session.add(
        AuditLogRecord(
            actor_id=actor_id,
            action=action,
            target_type=target_type,
            target_id=target_id,
            detail=detail or {},
        )
    )


class TrustRepository:
    def __init__(self, session: Session):
        self.session = session

    # -- verification -------------------------------------------------------
    def _verification(self, record: VerificationRequestRecord, user: UserRecord) -> VerificationRequest:
        return VerificationRequest(
            id=record.id,
            user_id=record.user_id,
            username=user.username,
            full_name=user.full_name,
            badge=Badge(record.badge),
            organisation=record.organisation,
            evidence_note=record.evidence_note,
            status=record.status,
            review_note=record.review_note,
            created_at=record.created_at,
            reviewed_at=record.reviewed_at,
        )

    def request_verification(self, user_id: str, payload: VerificationRequestCreate) -> VerificationRequest:
        if payload.badge == Badge.citizen:
            raise ValueError("not_requestable")
        user = self.session.get(UserRecord, user_id)
        if user is None:
            raise KeyError("user")
        if user.badge == payload.badge.value:
            raise ValueError("already_verified")
        pending = self.session.scalar(
            select(VerificationRequestRecord.id).where(
                VerificationRequestRecord.user_id == user_id,
                VerificationRequestRecord.status == "pending",
            )
        )
        if pending:
            raise ValueError("already_pending")
        record = VerificationRequestRecord(
            id=str(uuid4()),
            user_id=user_id,
            badge=payload.badge.value,
            organisation=payload.organisation,
            evidence_note=payload.evidence_note,
        )
        self.session.add(record)
        self.session.commit()
        return self._verification(record, user)

    def my_verifications(self, user_id: str) -> list[VerificationRequest]:
        user = self.session.get(UserRecord, user_id)
        rows = self.session.scalars(
            select(VerificationRequestRecord)
            .where(VerificationRequestRecord.user_id == user_id)
            .order_by(VerificationRequestRecord.created_at.desc())
        ).all()
        return [self._verification(row, user) for row in rows] if user else []

    def list_verifications(self, status_filter: str | None = "pending") -> list[VerificationRequest]:
        query = (
            select(VerificationRequestRecord, UserRecord)
            .join(UserRecord, UserRecord.id == VerificationRequestRecord.user_id)
            .order_by(VerificationRequestRecord.created_at)
        )
        if status_filter:
            query = query.where(VerificationRequestRecord.status == status_filter)
        return [self._verification(r, u) for r, u in self.session.execute(query).all()]

    def decide_verification(self, request_id: str, reviewer_id: str, approve: bool, note: str | None) -> VerificationRequest:
        record = self.session.get(VerificationRequestRecord, request_id)
        if record is None:
            raise KeyError("request")
        if record.status != "pending":
            raise ValueError("already_decided")
        if record.user_id == reviewer_id:
            raise PermissionError("self_review")
        if not approve and not (note and note.strip()):
            raise ValueError("reason_required")
        user = self.session.get(UserRecord, record.user_id)
        record.status = "approved" if approve else "rejected"
        record.reviewer_id = reviewer_id
        record.review_note = note
        record.reviewed_at = datetime.now(UTC)
        previous_badge = user.badge
        if approve:
            badge = Badge(record.badge)
            user.badge = badge.value
            role = BADGE_ROLE.get(badge)
            if role and role not in user.roles:
                user.roles = [*user.roles, role]
        add_audit(
            self.session,
            reviewer_id,
            "verification.approved" if approve else "verification.rejected",
            "user",
            user.id,
            {"badge": record.badge, "previous_badge": previous_badge, "request_id": record.id},
        )
        self.session.commit()
        return self._verification(record, user)

    # -- moderation reports ---------------------------------------------------
    def _target_exists(self, target_type: str, target_id: str) -> bool:
        models = {
            "post": [PostRecord],
            "comment": [CommentRecord],
            "thread": [ThreadRecord],
            "user": [UserRecord],
            "listing": [RentalRecord, JobRecord],
            "problem": [ComplaintRecord],
            "problem_comment": [ProblemCommentRecord],
        }[target_type]
        return any(self.session.get(model, target_id) is not None for model in models)

    @staticmethod
    def _report(record: ContentReportRecord) -> ContentReport:
        return ContentReport(
            id=record.id,
            target_type=record.target_type,
            target_id=record.target_id,
            reason=record.reason,
            detail=record.detail,
            status=record.status,
            review_note=record.review_note,
            created_at=record.created_at,
            reviewed_at=record.reviewed_at,
        )

    def create_report(self, reporter_id: str, payload: ContentReportCreate) -> ContentReport:
        if not self._target_exists(payload.target_type.value, payload.target_id):
            raise KeyError("target")
        if payload.target_type.value == "user" and payload.target_id == reporter_id:
            raise ValueError("self_report")
        duplicate = self.session.scalar(
            select(ContentReportRecord.id).where(
                ContentReportRecord.reporter_id == reporter_id,
                ContentReportRecord.target_type == payload.target_type.value,
                ContentReportRecord.target_id == payload.target_id,
            )
        )
        if duplicate:
            raise ValueError("duplicate")
        record = ContentReportRecord(
            id=str(uuid4()),
            reporter_id=reporter_id,
            target_type=payload.target_type.value,
            target_id=payload.target_id,
            reason=payload.reason.value,
            detail=payload.detail,
        )
        self.session.add(record)
        self.session.commit()
        return self._report(record)

    def list_reports(self, status_filter: str | None = "open", limit: int = 100) -> list[ContentReport]:
        query = select(ContentReportRecord).order_by(ContentReportRecord.created_at).limit(limit)
        if status_filter:
            query = query.where(ContentReportRecord.status == status_filter)
        return [self._report(row) for row in self.session.scalars(query).all()]

    def decide_report(self, report_id: str, reviewer_id: str, action_taken: bool, note: str | None) -> ContentReport:
        record = self.session.get(ContentReportRecord, report_id)
        if record is None:
            raise KeyError("report")
        if record.status != "open":
            raise ValueError("already_decided")
        record.status = "actioned" if action_taken else "dismissed"
        record.reviewer_id = reviewer_id
        record.review_note = note
        record.reviewed_at = datetime.now(UTC)
        add_audit(
            self.session,
            reviewer_id,
            f"report.{record.status}",
            record.target_type,
            record.target_id,
            {"report_id": record.id, "reason": record.reason},
        )
        self.session.commit()
        return self._report(record)

    # -- announcements --------------------------------------------------------
    def create_announcement(self, author_id: str, payload: AnnouncementCreate) -> Announcement:
        author = self.session.get(UserRecord, author_id)
        now = datetime.now(UTC)
        record = AnnouncementRecord(
            id=str(uuid4()),
            author_id=author_id,
            title=payload.title,
            body=payload.body,
            severity=payload.severity.value,
            locality=payload.locality,
            created_at=now,
            expires_at=now + timedelta(hours=payload.expires_in_hours) if payload.expires_in_hours else None,
        )
        self.session.add(record)
        add_audit(self.session, author_id, "announcement.published", "announcement", record.id, {"severity": record.severity})
        self.session.commit()
        return self._announcement(record, author)

    @staticmethod
    def _announcement(record: AnnouncementRecord, author: UserRecord) -> Announcement:
        return Announcement(
            id=record.id,
            title=record.title,
            body=record.body,
            severity=record.severity,
            locality=record.locality,
            author_name=author.full_name,
            author_badge=Badge(author.badge),
            created_at=record.created_at,
            expires_at=record.expires_at,
        )

    def end_announcement(self, announcement_id: str, actor: dict) -> None:
        record = self.session.get(AnnouncementRecord, announcement_id)
        if record is None:
            raise KeyError("announcement_not_found")
        if record.author_id != actor["id"] and "platform_admin" not in actor["roles"]:
            raise PermissionError("not_yours")
        record.expires_at = datetime.now(UTC)
        add_audit(self.session, actor["id"], "announcement.remove", "announcement", record.id)
        self.session.commit()

    def list_announcements(self, locality: str | None = None, limit: int = 30) -> list[Announcement]:
        now = datetime.now(UTC)
        query = (
            select(AnnouncementRecord, UserRecord)
            .join(UserRecord, UserRecord.id == AnnouncementRecord.author_id)
            .order_by(AnnouncementRecord.created_at.desc())
        )
        rows = []
        for record, author in self.session.execute(query).all():
            expires = aware(record.expires_at)
            if expires is not None and expires <= now:
                continue
            if locality and record.locality and record.locality.lower() != locality.lower():
                continue
            rows.append(self._announcement(record, author))
            if len(rows) >= limit:
                break
        return rows

    # -- audit + metrics --------------------------------------------------------
    def list_audit(self, limit: int = 100) -> list[AuditEntry]:
        query = (
            select(AuditLogRecord, UserRecord.username)
            .outerjoin(UserRecord, UserRecord.id == AuditLogRecord.actor_id)
            .order_by(AuditLogRecord.id.desc())
            .limit(limit)
        )
        return [
            AuditEntry(
                id=row.id,
                actor_id=row.actor_id,
                actor_username=username,
                action=row.action,
                target_type=row.target_type,
                target_id=row.target_id,
                detail=row.detail or {},
                created_at=row.created_at,
            )
            for row, username in self.session.execute(query).all()
        ]

    def metrics(self) -> Metrics:
        count = lambda column, *where: self.session.scalar(select(func.count(column)).where(*where)) or 0  # noqa: E731
        total = count(ComplaintRecord.id)
        resolved = count(ComplaintRecord.id, ComplaintRecord.status.in_({"resolved", "closed"}))
        open_count = count(ComplaintRecord.id, ComplaintRecord.status.notin_(CLOSED_COMPLAINTS))
        first_response: dict[str, datetime] = {}
        for complaint_id, created in self.session.execute(
            select(ComplaintHistoryRecord.complaint_id, func.min(ComplaintHistoryRecord.created_at)).group_by(
                ComplaintHistoryRecord.complaint_id
            )
        ).all():
            first_response[complaint_id] = aware(created)
        hours = []
        for complaint_id, created_at in self.session.execute(select(ComplaintRecord.id, ComplaintRecord.created_at)).all():
            responded = first_response.get(complaint_id)
            if responded:
                hours.append(max(0.0, (responded - aware(created_at)).total_seconds() / 3600))
        return Metrics(
            active_users=count(UserRecord.id, UserRecord.is_active.is_(True)),
            open_complaints=open_count,
            resolution_rate=round(resolved / total * 100, 1) if total else 0.0,
            pending_verifications=count(VerificationRequestRecord.id, VerificationRequestRecord.status == "pending"),
            service_bookings=count(ServiceBookingRecord.id),
            median_response_hours=round(median(hours), 1) if hours else 0.0,
        )
