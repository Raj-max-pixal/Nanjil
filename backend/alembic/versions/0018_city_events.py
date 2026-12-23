"""Festivals, holidays and public events.

Revision ID: 0018_city_events
Revises: 0017_problem_wall
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0018_city_events"
down_revision: str | None = "0017_problem_wall"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    text = lambda name, size: sa.Column(name, sa.String(size), nullable=False)  # noqa: E731
    op.create_table(
        "city_events",
        sa.Column("id", sa.String(48), primary_key=True),
        text("title", 140), text("title_ta", 160), text("kind", 12), text("basis", 10), text("link", 300), text("place", 160),
        text("town", 80), text("summary", 1200), text("summary_ta", 1200),
        sa.Column("day", sa.Date(), nullable=False), sa.Column("end_day", sa.Date(), nullable=False),
        text("time", 5), text("holiday", 8), text("price", 60), text("phone", 20),
        sa.Column("photo_url", sa.String(200)), text("status", 12), sa.Column("review_note", sa.String(300)),
        sa.Column("cancelled", sa.Boolean(), nullable=False),
        sa.Column("submitted_by", sa.String(36), sa.ForeignKey("users_app.id", ondelete="CASCADE")),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False))
    for column in ("end_day", "status", "submitted_by"):
        op.create_index(f"ix_city_events_{column}", "city_events", [column])
    op.create_table(
        "event_going",
        sa.Column("event_id", sa.String(48), sa.ForeignKey("city_events.id", ondelete="CASCADE"), primary_key=True),
        sa.Column("user_id", sa.String(36), sa.ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True))


def downgrade() -> None:
    op.drop_table("event_going")
    op.drop_table("city_events")
