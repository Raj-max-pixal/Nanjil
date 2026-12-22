"""Social sign-in and the encrypted document locker.

Revision ID: 0012_social_and_vault
Revises: 0011_report_details
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0012_social_and_vault"
down_revision: str | None = "0011_report_details"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def _user(**kwargs) -> sa.Column:
    return sa.Column("user_id", sa.String(36), sa.ForeignKey("users_app.id", ondelete="CASCADE"), nullable=False, **kwargs)


def _when(name: str = "created_at") -> sa.Column:
    return sa.Column(name, sa.DateTime(timezone=True), nullable=False)


def upgrade() -> None:
    op.create_table(
        "oauth_identities",
        sa.Column("provider", sa.String(20), primary_key=True),
        sa.Column("subject", sa.String(255), primary_key=True),
        _user(), _when())
    op.create_index("ix_oauth_identities_user_id", "oauth_identities", ["user_id"])
    op.create_table(
        "oauth_login_codes",
        sa.Column("code_hash", sa.String(64), primary_key=True),
        _user(), sa.Column("challenge", sa.String(64), nullable=False), _when("expires_at"))
    op.create_index("ix_oauth_login_codes_expires_at", "oauth_login_codes", ["expires_at"])
    op.create_table(
        "vaults",
        _user(primary_key=True),
        sa.Column("salt", sa.String(64), nullable=False),
        sa.Column("iterations", sa.Integer(), nullable=False),
        sa.Column("wrapped_key", sa.String(200), nullable=False), _when())
    op.create_table(
        "vault_documents",
        sa.Column("id", sa.String(36), primary_key=True),
        _user(), sa.Column("meta", sa.Text(), nullable=False),
        sa.Column("data", sa.LargeBinary(), nullable=False),
        sa.Column("size_bytes", sa.Integer(), nullable=False, server_default="0"), _when())
    op.create_index("ix_vault_documents_user_id", "vault_documents", ["user_id"])


def downgrade() -> None:
    for table in ("vault_documents", "vaults", "oauth_login_codes", "oauth_identities"):
        op.drop_table(table)
