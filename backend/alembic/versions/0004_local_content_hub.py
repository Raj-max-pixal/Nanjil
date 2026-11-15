"""Create threads and local content hub tables.

Revision ID: 0004_local_content_hub
Revises: 0003_places_reviews
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0004_local_content_hub"
down_revision: str | None = "0003_places_reviews"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "threads_app",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("author_id", sa.String(36), sa.ForeignKey("users_app.id", ondelete="CASCADE"), nullable=False),
        sa.Column("body", sa.Text(), nullable=False),
        sa.Column("reply_count", sa.Integer(), nullable=False),
        sa.Column("repost_count", sa.Integer(), nullable=False),
        sa.Column("like_count", sa.Integer(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_threads_app_author_id", "threads_app", ["author_id"])
    op.create_index("ix_threads_app_created_at", "threads_app", ["created_at"])
    op.create_table(
        "jobs_app",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("title", sa.String(140), nullable=False),
        sa.Column("company", sa.String(140), nullable=False),
        sa.Column("category", sa.String(40), nullable=False),
        sa.Column("locality", sa.String(100), nullable=False),
        sa.Column("pay", sa.String(80), nullable=False),
        sa.Column("description", sa.Text(), nullable=False),
        sa.Column("is_verified", sa.Boolean(), nullable=False),
        sa.Column("is_active", sa.Boolean(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_jobs_app_category", "jobs_app", ["category"])
    op.create_index("ix_jobs_app_locality", "jobs_app", ["locality"])
    op.create_table(
        "rentals_app",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("title", sa.String(140), nullable=False),
        sa.Column("rental_type", sa.String(40), nullable=False),
        sa.Column("locality", sa.String(100), nullable=False),
        sa.Column("price", sa.String(80), nullable=False),
        sa.Column("details", sa.Text(), nullable=False),
        sa.Column("contact_name", sa.String(100), nullable=False),
        sa.Column("is_verified", sa.Boolean(), nullable=False),
        sa.Column("is_available", sa.Boolean(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_rentals_app_rental_type", "rentals_app", ["rental_type"])
    op.create_index("ix_rentals_app_locality", "rentals_app", ["locality"])
    op.create_table(
        "events_app",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("title", sa.String(160), nullable=False),
        sa.Column("venue", sa.String(160), nullable=False),
        sa.Column("locality", sa.String(100), nullable=False),
        sa.Column("starts_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("summary", sa.Text(), nullable=False),
        sa.Column("category", sa.String(40), nullable=False),
        sa.Column("is_verified", sa.Boolean(), nullable=False),
    )
    op.create_index("ix_events_app_locality", "events_app", ["locality"])
    op.create_index("ix_events_app_starts_at", "events_app", ["starts_at"])
    op.create_index("ix_events_app_category", "events_app", ["category"])
    op.create_table(
        "news_app",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("category", sa.String(40), nullable=False),
        sa.Column("title", sa.String(180), nullable=False),
        sa.Column("summary", sa.Text(), nullable=False),
        sa.Column("source", sa.String(140), nullable=False),
        sa.Column("locality", sa.String(100), nullable=False),
        sa.Column("published_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("is_verified", sa.Boolean(), nullable=False),
    )
    op.create_index("ix_news_app_category", "news_app", ["category"])
    op.create_index("ix_news_app_locality", "news_app", ["locality"])
    op.create_index("ix_news_app_published_at", "news_app", ["published_at"])
    op.create_table(
        "fm_stations_app",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("name", sa.String(100), nullable=False),
        sa.Column("frequency", sa.String(20), nullable=False),
        sa.Column("description", sa.String(200), nullable=False),
        sa.Column("stream_url", sa.String(500), nullable=True),
        sa.Column("is_live", sa.Boolean(), nullable=False),
    )


def downgrade() -> None:
    op.drop_table("fm_stations_app")
    op.drop_table("news_app")
    op.drop_table("events_app")
    op.drop_table("rentals_app")
    op.drop_table("jobs_app")
    op.drop_table("threads_app")
