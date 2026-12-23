"""Private messages and the friends map.

Revision ID: 0024_chat
Revises: 0023_profiles
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0024_chat"
down_revision: str | None = "0023_profiles"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    user = lambda: sa.ForeignKey("users_app.id", ondelete="CASCADE")
    op.create_table("chat_messages", sa.Column("id", sa.Integer(), primary_key=True, autoincrement=True),
                    sa.Column("sender_id", sa.String(36), user(), nullable=False), sa.Column("recipient_id", sa.String(36), user(), nullable=False),
                    sa.Column("body", sa.String(500), nullable=False), sa.Column("lat", sa.Float()), sa.Column("lng", sa.Float()),
                    sa.Column("created_at", sa.DateTime(timezone=True), nullable=False), sa.Column("read_at", sa.DateTime(timezone=True)))
    op.create_index("ix_chat_messages_sender_id", "chat_messages", ["sender_id"])
    op.create_index("ix_chat_messages_recipient_id", "chat_messages", ["recipient_id"])
    op.create_table("presence", sa.Column("user_id", sa.String(36), user(), primary_key=True), sa.Column("lat", sa.Float(), nullable=False),
                    sa.Column("lng", sa.Float(), nullable=False), sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False))


def downgrade() -> None:
    op.drop_table("presence")
    op.drop_table("chat_messages")
