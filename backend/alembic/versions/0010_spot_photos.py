"""Visitor photos of tourist spots.

Revision ID: 0010_spot_photos
Revises: 0009_city_people
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0010_spot_photos"
down_revision: str | None = "0009_city_people"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "spot_photos",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("user_id", sa.String(36), nullable=False),
        sa.Column("spot_id", sa.String(60), nullable=False),
        sa.Column("name", sa.String(120), nullable=False, server_default=""),
        sa.Column("caption", sa.String(200), nullable=False, server_default=""),
        sa.Column("image", sa.LargeBinary(), nullable=False),
        sa.Column("thumb", sa.LargeBinary(), nullable=False),
        sa.Column("size_bytes", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("status", sa.String(12), nullable=False, server_default="pending"),
        sa.Column("review_note", sa.Text(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_spot_photos_user_id", "spot_photos", ["user_id"])
    op.create_index("ix_spot_photos_spot_id", "spot_photos", ["spot_id"])
    op.create_index("ix_spot_photos_status", "spot_photos", ["status"])


def downgrade() -> None:
    op.drop_table("spot_photos")
