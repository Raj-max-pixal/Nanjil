"""Charities and leftover function food.

Revision ID: 0021_charity
Revises: 0020_education
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0021_charity"
down_revision: str | None = "0020_education"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    when = lambda name: sa.Column(name, sa.DateTime(timezone=True), nullable=False)
    text = lambda name, size: sa.Column(name, sa.String(size), nullable=False)
    user = lambda name: sa.Column(name, sa.String(36), sa.ForeignKey("users_app.id", ondelete="CASCADE"), nullable=False)
    op.create_table("charities", sa.Column("id", sa.String(36), primary_key=True), user("owner_id"), text("name", 100), text("kind", 12),
                    text("town", 80), text("about", 500), text("phone", 15), text("status", 10), when("created_at"))
    op.create_index("ix_charities_owner_id", "charities", ["owner_id"], unique=True)
    op.create_index("ix_charities_status", "charities", ["status"])
    op.create_table("food_gifts", sa.Column("id", sa.String(36), primary_key=True), user("donor_id"),
                    sa.Column("charity_id", sa.String(36), sa.ForeignKey("charities.id", ondelete="SET NULL")), text("occasion", 16),
                    text("food", 300), sa.Column("people", sa.Integer(), nullable=False), sa.Column("veg", sa.Boolean(), nullable=False),
                    when("cooked_at"), when("pickup_by"), text("town", 80), text("address", 240), text("phone", 15), text("status", 10), when("created_at"))
    for column in ("donor_id", "charity_id", "pickup_by", "status"):
        op.create_index(f"ix_food_gifts_{column}", "food_gifts", [column])


def downgrade() -> None:
    op.drop_table("food_gifts")
    op.drop_table("charities")
