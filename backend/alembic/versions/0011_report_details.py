"""Reports keep their reporter, map pin and approved photo.

Revision ID: 0011_report_details
Revises: 0010_spot_photos
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0011_report_details"
down_revision: str | None = "0010_spot_photos"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column("complaints_app", sa.Column("reporter_id", sa.String(36), nullable=True))
    op.add_column("complaints_app", sa.Column("latitude", sa.Float(), nullable=True))
    op.add_column("complaints_app", sa.Column("longitude", sa.Float(), nullable=True))
    op.add_column("complaints_app", sa.Column("photo_url", sa.String(200), nullable=True))
    op.create_index("ix_complaints_app_reporter_id", "complaints_app", ["reporter_id"])


def downgrade() -> None:
    op.drop_index("ix_complaints_app_reporter_id", table_name="complaints_app")
    for name in ("photo_url", "longitude", "latitude", "reporter_id"):
        op.drop_column("complaints_app", name)
