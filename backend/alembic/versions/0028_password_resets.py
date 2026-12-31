"""One-time codes for a forgotten password.

Revision ID: 0028_password_resets
Revises: 0027_job_applications
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0028_password_resets"
down_revision: str | None = "0027_job_applications"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table("password_resets_app",
                    sa.Column("user_id", sa.String(36), sa.ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True),
                    sa.Column("code_hash", sa.String(64), nullable=False),
                    sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
                    sa.Column("tries", sa.Integer(), nullable=False))


def downgrade() -> None:
    op.drop_table("password_resets_app")
