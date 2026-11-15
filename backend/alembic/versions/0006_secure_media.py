"""Add quarantined media uploads and post/report attachment links.

Revision ID: 0006_secure_media
Revises: 0005_services_and_bookings
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0006_secure_media"
down_revision: str | None = "0005_services_and_bookings"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "media_app",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column(
            "owner_id",
            sa.String(36),
            sa.ForeignKey("users_app.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("purpose", sa.String(24), nullable=False),
        sa.Column("original_name", sa.String(180), nullable=False),
        sa.Column("content_type", sa.String(80), nullable=False),
        sa.Column("declared_size_bytes", sa.Integer(), nullable=False),
        sa.Column("size_bytes", sa.Integer(), nullable=True),
        sa.Column("sha256", sa.String(64), nullable=True),
        sa.Column("status", sa.String(24), nullable=False),
        sa.Column("storage_key", sa.String(300), nullable=True),
        sa.Column(
            "post_id",
            sa.String(36),
            sa.ForeignKey("posts_app.id", ondelete="CASCADE"),
            nullable=True,
        ),
        sa.Column(
            "complaint_id",
            sa.String(36),
            sa.ForeignKey("complaints_app.id", ondelete="CASCADE"),
            nullable=True,
        ),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    for column in (
        "owner_id",
        "purpose",
        "sha256",
        "status",
        "post_id",
        "complaint_id",
        "created_at",
    ):
        op.create_index(f"ix_media_app_{column}", "media_app", [column])


def downgrade() -> None:
    op.drop_table("media_app")
