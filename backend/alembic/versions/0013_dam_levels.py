"""Daily dam water levels.

Revision ID: 0013_dam_levels
Revises: 0012_social_and_vault
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0013_dam_levels"
down_revision: str | None = "0012_social_and_vault"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "dam_levels",
        sa.Column("dam", sa.String(40), primary_key=True),
        sa.Column("day", sa.Date(), primary_key=True),
        sa.Column("level_ft", sa.Float(), nullable=False),
        sa.Column("storage_mcft", sa.Float(), nullable=False),
        sa.Column("inflow_cusecs", sa.Float()),
        sa.Column("outflow_cusecs", sa.Float()))
    op.create_index("ix_dam_levels_day", "dam_levels", ["day"])


def downgrade() -> None:
    op.drop_table("dam_levels")
