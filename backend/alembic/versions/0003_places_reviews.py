"""Create places, reviews, and location-linked posts.

Revision ID: 0003_places_reviews
Revises: 0002_community_social
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0003_places_reviews"
down_revision: str | None = "0002_community_social"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "places_app",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("name", sa.String(140), nullable=False),
        sa.Column("category", sa.String(40), nullable=False),
        sa.Column("locality", sa.String(100), nullable=False),
        sa.Column("summary", sa.Text(), nullable=False),
        sa.Column("rating", sa.Float(), nullable=False),
        sa.Column("review_count", sa.Integer(), nullable=False),
        sa.Column("price_range", sa.String(40), nullable=True),
        sa.Column("image_url", sa.String(500), nullable=True),
        sa.Column("latitude", sa.Float(), nullable=False),
        sa.Column("longitude", sa.Float(), nullable=False),
        sa.Column("open_now", sa.Boolean(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_places_app_name", "places_app", ["name"])
    op.create_index("ix_places_app_category", "places_app", ["category"])
    op.create_index("ix_places_app_locality", "places_app", ["locality"])

    op.create_table(
        "place_reviews_app",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column(
            "place_id",
            sa.String(36),
            sa.ForeignKey("places_app.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "author_id",
            sa.String(36),
            sa.ForeignKey("users_app.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("rating", sa.Float(), nullable=False),
        sa.Column("body", sa.Text(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.UniqueConstraint("place_id", "author_id", name="uq_place_review_author"),
    )
    op.create_index(
        "ix_place_reviews_app_place_id", "place_reviews_app", ["place_id"]
    )
    op.create_index(
        "ix_place_reviews_app_author_id", "place_reviews_app", ["author_id"]
    )

    with op.batch_alter_table("posts_app") as batch_op:
        batch_op.add_column(sa.Column("place_id", sa.String(36), nullable=True))
        batch_op.create_foreign_key(
            "fk_posts_app_place_id",
            "places_app",
            ["place_id"],
            ["id"],
            ondelete="SET NULL",
        )
        batch_op.create_index("ix_posts_app_place_id", ["place_id"])


def downgrade() -> None:
    with op.batch_alter_table("posts_app") as batch_op:
        batch_op.drop_index("ix_posts_app_place_id")
        batch_op.drop_constraint("fk_posts_app_place_id", type_="foreignkey")
        batch_op.drop_column("place_id")
    op.drop_table("place_reviews_app")
    op.drop_table("places_app")
