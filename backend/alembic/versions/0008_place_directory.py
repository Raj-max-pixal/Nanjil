"""Place directory: contact details, video, source, approval status.

Revision ID: 0008_place_directory
Revises: 0007_trust_and_safety
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0008_place_directory"
down_revision: str | None = "0007_trust_and_safety"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    with op.batch_alter_table("places_app") as batch:
        batch.add_column(sa.Column("address", sa.String(200), nullable=True))
        batch.add_column(sa.Column("phone", sa.String(60), nullable=True))
        batch.add_column(sa.Column("website", sa.String(300), nullable=True))
        batch.add_column(sa.Column("hours", sa.String(200), nullable=True))
        batch.add_column(sa.Column("video_url", sa.String(500), nullable=True))
        batch.add_column(sa.Column("status", sa.String(12), nullable=False, server_default="approved"))
        batch.add_column(sa.Column("source", sa.String(16), nullable=False, server_default="curated"))
        batch.add_column(sa.Column("osm_ref", sa.String(24), nullable=True))
        batch.add_column(sa.Column("submitted_by", sa.String(36), nullable=True))
        batch.add_column(sa.Column("review_note", sa.Text(), nullable=True))
    op.create_index("ix_places_app_status", "places_app", ["status"])
    op.create_index("ix_places_app_submitted_by", "places_app", ["submitted_by"])
    op.create_index("ix_places_app_osm_ref", "places_app", ["osm_ref"], unique=True)
    op.create_index("ix_places_app_category_status", "places_app", ["category", "status"])


def downgrade() -> None:
    for name in ("ix_places_app_category_status", "ix_places_app_osm_ref", "ix_places_app_submitted_by", "ix_places_app_status"):
        op.drop_index(name, table_name="places_app")
    with op.batch_alter_table("places_app") as batch:
        for column in ("review_note", "submitted_by", "osm_ref", "source", "status", "video_url", "hours", "website", "phone", "address"):
            batch.drop_column(column)
