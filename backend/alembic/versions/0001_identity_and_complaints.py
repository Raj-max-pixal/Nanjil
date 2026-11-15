"""Create persistent identity and complaint tables.

Revision ID: 0001_identity_and_complaints
Revises:
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0001_identity_and_complaints"
down_revision: str | None = None
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "users_app",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("username", sa.String(30), nullable=False),
        sa.Column("full_name", sa.String(100), nullable=False),
        sa.Column("password_hash", sa.String(255), nullable=False),
        sa.Column("roles", sa.JSON(), nullable=False),
        sa.Column("badge", sa.String(32), nullable=False),
        sa.Column("locality", sa.String(100), nullable=False),
        sa.Column("is_active", sa.Boolean(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_users_app_username", "users_app", ["username"], unique=True)
    op.create_index("ix_users_app_locality", "users_app", ["locality"])
    op.create_table(
        "refresh_sessions_app",
        sa.Column("token_hash", sa.String(64), primary_key=True),
        sa.Column("user_id", sa.String(36), sa.ForeignKey("users_app.id", ondelete="CASCADE"), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("revoked", sa.Boolean(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_refresh_sessions_app_user_id", "refresh_sessions_app", ["user_id"])
    op.create_table(
        "complaints_app",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("reference", sa.String(32), nullable=False),
        sa.Column("title", sa.String(140), nullable=False),
        sa.Column("category", sa.String(80), nullable=False),
        sa.Column("description", sa.Text(), nullable=False),
        sa.Column("locality", sa.String(120), nullable=False),
        sa.Column("status", sa.String(32), nullable=False),
        sa.Column("acknowledgement", sa.String(32), nullable=False),
        sa.Column("department", sa.String(120), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_complaints_app_reference", "complaints_app", ["reference"], unique=True)
    op.create_index("ix_complaints_app_category", "complaints_app", ["category"])
    op.create_index("ix_complaints_app_locality", "complaints_app", ["locality"])
    op.create_index("ix_complaints_app_status", "complaints_app", ["status"])
    op.create_index("ix_complaints_app_queue", "complaints_app", ["status", "created_at"])
    op.create_table(
        "complaint_history_app",
        sa.Column("id", sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column("complaint_id", sa.String(36), nullable=False),
        sa.Column("from_status", sa.String(32), nullable=True),
        sa.Column("to_status", sa.String(32), nullable=False),
        sa.Column("actor_id", sa.String(36), nullable=False),
        sa.Column("public_note", sa.Text(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_complaint_history_app_complaint_id", "complaint_history_app", ["complaint_id"])
    op.create_index("ix_complaint_history_app_actor_id", "complaint_history_app", ["actor_id"])


def downgrade() -> None:
    op.drop_table("complaint_history_app")
    op.drop_table("complaints_app")
    op.drop_table("refresh_sessions_app")
    op.drop_table("users_app")
