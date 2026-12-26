"""Android phones that ask for their own alerts.

Revision ID: 0025_alert_phones
Revises: 0024_chat
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0025_alert_phones"
down_revision: str | None = "0024_chat"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table("alert_phones", sa.Column("key_hash", sa.String(64), primary_key=True),
                    sa.Column("user_id", sa.String(36), sa.ForeignKey("users_app.id", ondelete="CASCADE")),
                    sa.Column("language", sa.String(2), nullable=False), sa.Column("seen_at", sa.DateTime(timezone=True), nullable=False))
    op.create_index("ix_alert_phones_user_id", "alert_phones", ["user_id"])
    op.create_index("ix_alert_phones_seen_at", "alert_phones", ["seen_at"])


def downgrade() -> None:
    op.drop_table("alert_phones")
