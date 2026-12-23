"""Support, comments and moderation for city problems.

Revision ID: 0017_problem_wall
Revises: 0016_alerts_travel_homefood
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0017_problem_wall"
down_revision: str | None = "0016_alerts_travel_homefood"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column("complaints_app", sa.Column("show_name", sa.Boolean(), nullable=False, server_default=sa.false()))
    op.add_column("complaints_app", sa.Column("hidden", sa.String(10), nullable=False, server_default=""))
    op.create_table(
        "problem_supports",
        sa.Column("problem_id", sa.String(36), sa.ForeignKey("complaints_app.id", ondelete="CASCADE"), primary_key=True),
        sa.Column("user_id", sa.String(36), sa.ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False))
    op.create_table(
        "problem_comments",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("problem_id", sa.String(36), sa.ForeignKey("complaints_app.id", ondelete="CASCADE"), nullable=False),
        sa.Column("author_id", sa.String(36), sa.ForeignKey("users_app.id", ondelete="CASCADE"), nullable=False),
        sa.Column("body", sa.String(800), nullable=False),
        sa.Column("hidden", sa.String(10), nullable=False, server_default=""),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False))
    op.create_index("ix_problem_comments_problem_id", "problem_comments", ["problem_id"])
    op.create_index("ix_problem_comments_author_id", "problem_comments", ["author_id"])


def downgrade() -> None:
    op.drop_table("problem_comments")
    op.drop_table("problem_supports")
    op.drop_column("complaints_app", "hidden")
    op.drop_column("complaints_app", "show_name")
