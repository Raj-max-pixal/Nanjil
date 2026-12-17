"""People of Kumari: opt-in pins for the 3D district map.

Revision ID: 0009_city_people
Revises: 0008_place_directory
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0009_city_people"
down_revision: str | None = "0008_place_directory"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "city_people",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("user_id", sa.String(36), nullable=False),
        sa.Column("name", sa.String(120), nullable=False, server_default=""),
        sa.Column("headline", sa.String(80), nullable=False, server_default=""),
        sa.Column("building", sa.String(240), nullable=False, server_default=""),
        sa.Column("town", sa.String(40), nullable=False, server_default=""),
        sa.Column("latitude", sa.Float(), nullable=False, server_default="0"),
        sa.Column("longitude", sa.Float(), nullable=False, server_default="0"),
        sa.Column("link", sa.String(300), nullable=True),
        sa.Column("status", sa.String(12), nullable=False, server_default="pending"),
        sa.Column("review_note", sa.Text(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_city_people_user_id", "city_people", ["user_id"], unique=True)
    op.create_index("ix_city_people_town", "city_people", ["town"])
    op.create_index("ix_city_people_status", "city_people", ["status"])


def downgrade() -> None:
    op.drop_table("city_people")
