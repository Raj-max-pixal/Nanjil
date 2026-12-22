"""Salons, their services, bookings, reviews and ownership requests.

Revision ID: 0014_salons
Revises: 0013_dam_levels
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0014_salons"
down_revision: str | None = "0013_dam_levels"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def _text(name: str, size: int, **kwargs) -> sa.Column:
    return sa.Column(name, sa.String(size), nullable=False, **kwargs)


def _number(name: str) -> sa.Column:
    return sa.Column(name, sa.Integer(), nullable=False)


def _when(name: str) -> sa.Column:
    return sa.Column(name, sa.DateTime(timezone=True), nullable=False)


def _salon(**kwargs) -> sa.Column:
    return sa.Column("salon_id", sa.String(48), sa.ForeignKey("salons.id", ondelete="CASCADE"), nullable=False, **kwargs)


def _user(name: str, **kwargs) -> sa.Column:
    return sa.Column(name, sa.String(36), sa.ForeignKey("users_app.id", ondelete="CASCADE"), nullable=False, **kwargs)


def upgrade() -> None:
    op.create_table(
        "salons",
        sa.Column("id", sa.String(48), primary_key=True),
        _text("name", 120), _text("area", 80), _text("address", 240),
        sa.Column("latitude", sa.Float()), sa.Column("longitude", sa.Float()),
        _text("phone", 15), _text("serves", 8), _text("about", 600),
        sa.Column("hours", sa.JSON()), _text("hours_note", 80),
        _text("website", 300), _text("source_url", 300),
        sa.Column("owner_id", sa.String(36), sa.ForeignKey("users_app.id", ondelete="SET NULL")),
        _text("status", 12), sa.Column("review_note", sa.Text()),
        sa.Column("taking_bookings", sa.Boolean(), nullable=False),
        sa.Column("auto_confirm", sa.Boolean(), nullable=False),
        _number("chairs"), _when("created_at"))
    op.create_table(
        "salon_services",
        sa.Column("id", sa.String(36), primary_key=True), _salon(),
        _text("name", 80), _number("price"), _number("minutes"), _number("position"))
    op.create_table(
        "salon_claims",
        sa.Column("id", sa.String(36), primary_key=True), _salon(), _user("user_id"),
        _text("phone", 15), _text("message", 400), _text("status", 12),
        sa.Column("review_note", sa.Text()), _when("created_at"))
    op.create_table(
        "salon_bookings",
        sa.Column("id", sa.String(36), primary_key=True), _salon(), _user("customer_id"),
        _text("service_name", 80), _number("price"), _number("minutes"),
        sa.Column("day", sa.Date(), nullable=False), _number("start_minute"),
        _text("customer_name", 100), _text("phone", 15), _text("note", 300),
        _text("status", 12), _text("reason", 200), _when("created_at"), _when("updated_at"))
    op.create_table(
        "salon_reviews",
        _salon(primary_key=True), _user("author_id", primary_key=True),
        _number("rating"), _text("body", 800), _when("created_at"))
    for table, columns in {
        "salons": ("area", "owner_id", "status"), "salon_services": ("salon_id",),
        "salon_claims": ("salon_id", "user_id", "status"),
        "salon_bookings": ("salon_id", "customer_id", "day", "status"),
    }.items():
        for column in columns:
            op.create_index(f"ix_{table}_{column}", table, [column])


def downgrade() -> None:
    for table in ("salon_reviews", "salon_bookings", "salon_claims", "salon_services", "salons"):
        op.drop_table(table)
