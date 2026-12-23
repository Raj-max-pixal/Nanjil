"""Alerts, stays and rentals by date, and home-cooked food.

Revision ID: 0016_alerts_travel_homefood
Revises: 0015_shops
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0016_alerts_travel_homefood"
down_revision: str | None = "0015_shops"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

ADDED = {
    "salons": lambda: [sa.Column("prices_from", sa.Date()), sa.Column("fssai", sa.String(14), nullable=False, server_default="")],
    "salon_services": lambda: [
        sa.Column("details", sa.String(240), nullable=False, server_default=""),
        sa.Column("unit", sa.String(8), nullable=False, server_default=""),
        sa.Column("days", sa.Integer(), nullable=False, server_default="1"),
        sa.Column("stock", sa.Integer()),
        sa.Column("food", sa.String(8), nullable=False, server_default=""),
        sa.Column("for_day", sa.Date())],
    "salon_bookings": lambda: [
        sa.Column("item_id", sa.String(36)),
        sa.Column("units", sa.Integer(), nullable=False, server_default="1"),
        sa.Column("end_day", sa.Date())],
}


def _user() -> sa.Column:
    return sa.Column("user_id", sa.String(36), sa.ForeignKey("users_app.id", ondelete="CASCADE"), nullable=False)


def upgrade() -> None:
    for table, columns in ADDED.items():
        for column in columns():
            op.add_column(table, column)
    op.create_index("ix_salon_bookings_item_id", "salon_bookings", ["item_id"])
    op.create_table(
        "alerts",
        sa.Column("id", sa.String(36), primary_key=True), _user(),
        sa.Column("code", sa.String(32), nullable=False), sa.Column("data", sa.JSON(), nullable=False),
        sa.Column("read", sa.Boolean(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False))
    op.create_index("ix_alerts_user_id", "alerts", ["user_id"])
    op.create_index("ix_alerts_created_at", "alerts", ["created_at"])
    op.create_table(
        "push_subscriptions",
        sa.Column("endpoint", sa.String(600), primary_key=True), _user(),
        sa.Column("p256dh", sa.String(120), nullable=False), sa.Column("auth", sa.String(60), nullable=False),
        sa.Column("language", sa.String(2), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False))
    op.create_index("ix_push_subscriptions_user_id", "push_subscriptions", ["user_id"])
    op.create_table("app_keys", sa.Column("name", sa.String(40), primary_key=True), sa.Column("value", sa.Text(), nullable=False))


def downgrade() -> None:
    for table in ("app_keys", "push_subscriptions", "alerts"):
        op.drop_table(table)
    op.drop_index("ix_salon_bookings_item_id", "salon_bookings")
    for table, columns in ADDED.items():
        for column in columns():
            op.drop_column(table, column.name)
