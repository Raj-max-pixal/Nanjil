"""Schools and colleges, and social links for every place.

Revision ID: 0020_education
Revises: 0019_board
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0020_education"
down_revision: str | None = "0019_board"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column("salons", sa.Column("links", sa.JSON(), nullable=False, server_default=sa.text("'{}'")))
    op.add_column("salons", sa.Column("facts", sa.JSON(), nullable=False, server_default=sa.text("'{}'")))
    op.add_column("salon_reviews", sa.Column("role", sa.String(8), nullable=False, server_default=""))


def downgrade() -> None:
    op.drop_column("salon_reviews", "role")
    op.drop_column("salons", "facts")
    op.drop_column("salons", "links")
