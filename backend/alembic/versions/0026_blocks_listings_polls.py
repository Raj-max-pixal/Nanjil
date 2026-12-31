"""Blocking, job and rental posts by people, and polls.

Revision ID: 0026_blocks_listings_polls
Revises: 0025_alert_phones
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0026_blocks_listings_polls"
down_revision: str | None = "0025_alert_phones"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    for table in ("jobs_app", "rentals_app"):
        op.add_column(table, sa.Column("posted_by", sa.String(36), nullable=True))
        op.add_column(table, sa.Column("phone", sa.String(20), nullable=False, server_default=""))
        op.add_column(table, sa.Column("status", sa.String(12), nullable=False, server_default="approved"))
        op.create_index(f"ix_{table}_posted_by", table, ["posted_by"])
        op.create_index(f"ix_{table}_status", table, ["status"])
    person = lambda name: sa.Column(name, sa.String(36), sa.ForeignKey("users_app.id", ondelete="CASCADE"), primary_key=True)
    op.create_table("blocks_app", person("blocker_id"), person("blocked_id"), sa.Column("created_at", sa.DateTime(timezone=True), nullable=False))
    op.create_index("ix_blocks_app_blocked_id", "blocks_app", ["blocked_id"])
    op.create_table("polls_app", sa.Column("id", sa.String(36), primary_key=True), sa.Column("question", sa.String(200), nullable=False),
                    sa.Column("options", sa.JSON(), nullable=False), sa.Column("closes_on", sa.Date(), nullable=False),
                    sa.Column("created_at", sa.DateTime(timezone=True), nullable=False))
    op.create_index("ix_polls_app_closes_on", "polls_app", ["closes_on"])
    op.create_table("poll_votes_app", sa.Column("poll_id", sa.String(36), sa.ForeignKey("polls_app.id", ondelete="CASCADE"), primary_key=True),
                    person("user_id"), sa.Column("choice", sa.Integer(), nullable=False))
    op.create_index("ix_poll_votes_app_user_id", "poll_votes_app", ["user_id"])


def downgrade() -> None:
    for table in ("poll_votes_app", "polls_app", "blocks_app"):
        op.drop_table(table)
    for table in ("jobs_app", "rentals_app"):
        for column in ("status", "posted_by"):
            op.drop_index(f"ix_{table}_{column}", table)
        for column in ("status", "phone", "posted_by"):
            op.drop_column(table, column)
