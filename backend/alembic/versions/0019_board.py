"""Lost and found, blood requests and donors.

Revision ID: 0019_board
Revises: 0018_city_events
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0019_board"
down_revision: str | None = "0018_city_events"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    text = lambda name, size: sa.Column(name, sa.String(size), nullable=False)  # noqa: E731
    user = lambda name, **kw: sa.Column(name, sa.String(36), sa.ForeignKey("users_app.id", ondelete="CASCADE"), nullable=False, **kw)  # noqa: E731
    made = lambda: sa.Column("created_at", sa.DateTime(timezone=True), nullable=False)  # noqa: E731
    op.create_table(
        "board_posts",
        sa.Column("id", sa.String(36), primary_key=True), user("author_id"),
        text("kind", 8), text("category", 16), text("title", 100), text("details", 800), text("town", 80), text("place", 160),
        sa.Column("day", sa.Date(), nullable=False), text("blood_group", 3), sa.Column("units", sa.Integer(), nullable=False),
        text("phone", 15), sa.Column("photo_url", sa.String(200)), sa.Column("closed", sa.Boolean(), nullable=False),
        text("hidden", 10), sa.Column("alerted", sa.Integer(), nullable=False), made())
    op.create_index("ix_board_posts_author_id", "board_posts", ["author_id"])
    op.create_index("ix_board_posts_kind", "board_posts", ["kind"])
    op.create_table(
        "board_replies",
        sa.Column("post_id", sa.String(36), sa.ForeignKey("board_posts.id", ondelete="CASCADE"), primary_key=True),
        user("user_id", primary_key=True), text("note", 500), text("phone", 15), made())
    op.create_table("blood_donors", user("user_id", primary_key=True), text("blood_group", 3), made())
    op.create_index("ix_blood_donors_blood_group", "blood_donors", ["blood_group"])


def downgrade() -> None:
    for table in ("blood_donors", "board_replies", "board_posts"):
        op.drop_table(table)
