"""Where a person sharing their place says they are going.

Revision ID: 0029_going_to
Revises: 0028_password_resets
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0029_going_to"
down_revision: str | None = "0028_password_resets"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column("presence", sa.Column("going_to", sa.String(60), nullable=False, server_default=""))


def downgrade() -> None:
    op.drop_column("presence", "going_to")
