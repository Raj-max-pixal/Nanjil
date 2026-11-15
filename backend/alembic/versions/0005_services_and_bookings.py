"""Persist service providers, availability, and bookings.

Revision ID: 0005_services_and_bookings
Revises: 0004_local_content_hub
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0005_services_and_bookings"
down_revision: str | None = "0004_local_content_hub"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "service_providers_app",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column(
            "provider_user_id",
            sa.String(36),
            sa.ForeignKey("users_app.id", ondelete="SET NULL"),
            nullable=True,
            unique=True,
        ),
        sa.Column("name", sa.String(140), nullable=False),
        sa.Column("category", sa.String(80), nullable=False),
        sa.Column("locality", sa.String(100), nullable=False),
        sa.Column("description", sa.Text(), nullable=False),
        sa.Column("service_area", sa.String(180), nullable=False),
        sa.Column("rating", sa.Float(), nullable=False),
        sa.Column("jobs_completed", sa.Integer(), nullable=False),
        sa.Column("availability", sa.String(80), nullable=False),
        sa.Column("average_response_minutes", sa.Integer(), nullable=True),
        sa.Column("starting_price", sa.Integer(), nullable=True),
        sa.Column("is_available", sa.Boolean(), nullable=False),
        sa.Column("is_verified", sa.Boolean(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index(
        "ix_service_providers_app_name", "service_providers_app", ["name"]
    )
    op.create_index(
        "ix_service_providers_app_category",
        "service_providers_app",
        ["category"],
    )
    op.create_index(
        "ix_service_providers_app_locality",
        "service_providers_app",
        ["locality"],
    )
    op.create_index(
        "ix_service_providers_app_is_available",
        "service_providers_app",
        ["is_available"],
    )
    op.create_index(
        "ix_service_providers_app_is_verified",
        "service_providers_app",
        ["is_verified"],
    )

    op.create_table(
        "service_bookings_app",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column(
            "customer_id",
            sa.String(36),
            sa.ForeignKey("users_app.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "provider_id",
            sa.String(36),
            sa.ForeignKey("service_providers_app.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("service_type", sa.String(100), nullable=False),
        sa.Column("description", sa.Text(), nullable=False),
        sa.Column("locality", sa.String(100), nullable=False),
        sa.Column("preferred_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("status", sa.String(32), nullable=False),
        sa.Column("quoted_price", sa.Integer(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index(
        "ix_service_bookings_app_customer_id",
        "service_bookings_app",
        ["customer_id"],
    )
    op.create_index(
        "ix_service_bookings_app_provider_id",
        "service_bookings_app",
        ["provider_id"],
    )
    op.create_index(
        "ix_service_bookings_app_locality",
        "service_bookings_app",
        ["locality"],
    )
    op.create_index(
        "ix_service_bookings_app_status",
        "service_bookings_app",
        ["status"],
    )
    op.create_index(
        "ix_service_bookings_app_created_at",
        "service_bookings_app",
        ["created_at"],
    )
    op.create_index(
        "ix_service_bookings_customer_status",
        "service_bookings_app",
        ["customer_id", "status"],
    )


def downgrade() -> None:
    op.drop_table("service_bookings_app")
    op.drop_table("service_providers_app")
