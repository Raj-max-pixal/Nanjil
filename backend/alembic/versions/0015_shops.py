"""Shops and restaurants beside salons, with orders to collect.

Revision ID: 0015_shops
Revises: 0014_salons
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0015_shops"
down_revision: str | None = "0014_salons"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column("salons", sa.Column("kind", sa.String(16), nullable=False, server_default="salon"))
    op.create_index("ix_salons_kind", "salons", ["kind"])
    op.add_column("salon_bookings", sa.Column("items", sa.JSON()))


def downgrade() -> None:
    op.drop_column("salon_bookings", "items")
    op.drop_index("ix_salons_kind", "salons")
    op.drop_column("salons", "kind")
