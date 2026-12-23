"""Planted trees and the plastic pledge.

Revision ID: 0022_green
Revises: 0021_charity
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0022_green"
down_revision: str | None = "0021_charity"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    user = lambda **more: sa.Column("user_id", sa.String(36), sa.ForeignKey("users_app.id", ondelete="CASCADE"), nullable=False, **more)
    made = lambda: sa.Column("created_at", sa.DateTime(timezone=True), nullable=False)
    op.create_table("planted_trees", sa.Column("id", sa.String(36), primary_key=True), user(), sa.Column("species", sa.String(16), nullable=False),
                    sa.Column("count", sa.Integer(), nullable=False), sa.Column("town", sa.String(80), nullable=False),
                    sa.Column("place", sa.String(120), nullable=False), made())
    op.create_index("ix_planted_trees_user_id", "planted_trees", ["user_id"])
    op.create_index("ix_planted_trees_created_at", "planted_trees", ["created_at"])
    op.create_table("plastic_pledges", user(primary_key=True), made())


def downgrade() -> None:
    op.drop_table("plastic_pledges")
    op.drop_table("planted_trees")
