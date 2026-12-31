"""Authenticator app codes for staff sign-in.

Revision ID: 0030_two_factor
Revises: 0029_going_to
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0030_two_factor"
down_revision: str | None = "0029_going_to"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table("two_factor_app",
                    sa.Column("user_id", sa.String(36), sa.ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True),
                    sa.Column("secret", sa.String(64), nullable=False), sa.Column("enabled", sa.Boolean(), nullable=False),
                    sa.Column("recovery", sa.JSON(), nullable=False), sa.Column("last_step", sa.Integer(), nullable=False))


def downgrade() -> None:
    op.drop_table("two_factor_app")
