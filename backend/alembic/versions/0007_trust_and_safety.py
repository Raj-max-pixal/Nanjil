"""Add audit log, verification requests, content reports and announcements.

Revision ID: 0007_trust_and_safety
Revises: 0006_secure_media
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0007_trust_and_safety"
down_revision: str | None = "0006_secure_media"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

user_fk = lambda: sa.ForeignKey("users_app.id", ondelete="CASCADE")  # noqa: E731


def upgrade() -> None:
    op.create_table(
        "audit_log_app",
        sa.Column("id", sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column("actor_id", sa.String(36), nullable=False, index=True),
        sa.Column("action", sa.String(64), nullable=False, index=True),
        sa.Column("target_type", sa.String(32), nullable=False),
        sa.Column("target_id", sa.String(64), nullable=False),
        sa.Column("detail", sa.JSON(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, index=True),
    )
    op.create_table(
        "verification_requests_app",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("user_id", sa.String(36), user_fk(), nullable=False, index=True),
        sa.Column("badge", sa.String(32), nullable=False),
        sa.Column("organisation", sa.String(160), nullable=True),
        sa.Column("evidence_note", sa.Text(), nullable=False),
        sa.Column("status", sa.String(16), nullable=False, index=True),
        sa.Column("reviewer_id", sa.String(36), nullable=True),
        sa.Column("review_note", sa.Text(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("reviewed_at", sa.DateTime(timezone=True), nullable=True),
    )
    op.create_table(
        "content_reports_app",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("reporter_id", sa.String(36), user_fk(), nullable=False, index=True),
        sa.Column("target_type", sa.String(24), nullable=False),
        sa.Column("target_id", sa.String(64), nullable=False),
        sa.Column("reason", sa.String(32), nullable=False),
        sa.Column("detail", sa.Text(), nullable=True),
        sa.Column("status", sa.String(16), nullable=False, index=True),
        sa.Column("reviewer_id", sa.String(36), nullable=True),
        sa.Column("review_note", sa.Text(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("reviewed_at", sa.DateTime(timezone=True), nullable=True),
        sa.UniqueConstraint("reporter_id", "target_type", "target_id", name="uq_report_once_per_user"),
    )
    op.create_table(
        "announcements_app",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("author_id", sa.String(36), user_fk(), nullable=False, index=True),
        sa.Column("title", sa.String(140), nullable=False),
        sa.Column("body", sa.Text(), nullable=False),
        sa.Column("severity", sa.String(16), nullable=False),
        sa.Column("locality", sa.String(120), nullable=True, index=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, index=True),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=True),
    )


def downgrade() -> None:
    for table in ("announcements_app", "content_reports_app", "verification_requests_app", "audit_log_app"):
        op.drop_table(table)
