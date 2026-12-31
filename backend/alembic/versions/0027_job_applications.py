"""Applications to jobs that people posted.

Revision ID: 0027_job_applications
Revises: 0026_blocks_listings_polls
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0027_job_applications"
down_revision: str | None = "0026_blocks_listings_polls"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table("job_applications_app",
                    sa.Column("job_id", sa.String(36), sa.ForeignKey("jobs_app.id", ondelete="CASCADE"), primary_key=True),
                    sa.Column("user_id", sa.String(36), sa.ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True),
                    sa.Column("note", sa.String(500), nullable=False), sa.Column("phone", sa.String(20), nullable=False),
                    sa.Column("status", sa.String(12), nullable=False), sa.Column("created_at", sa.DateTime(timezone=True), nullable=False))
    op.create_index("ix_job_applications_app_user_id", "job_applications_app", ["user_id"])


def downgrade() -> None:
    op.drop_table("job_applications_app")
