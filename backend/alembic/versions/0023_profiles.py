"""Profile bio and picture.

Revision ID: 0023_profiles
Revises: 0022_green
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0023_profiles"
down_revision: str | None = "0022_green"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table("user_profiles", sa.Column("user_id", sa.String(36), sa.ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True),
                    sa.Column("bio", sa.String(160), nullable=False), sa.Column("avatar_url", sa.String(200)))


def downgrade() -> None:
    op.drop_table("user_profiles")
