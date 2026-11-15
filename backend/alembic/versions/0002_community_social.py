"""Create persistent community social tables.

Revision ID: 0002_community_social
Revises: 0001_identity_and_complaints
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0002_community_social"
down_revision: str | None = "0001_identity_and_complaints"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "posts_app",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column(
            "author_id",
            sa.String(36),
            sa.ForeignKey("users_app.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("category", sa.String(80), nullable=False),
        sa.Column("body", sa.Text(), nullable=False),
        sa.Column("location", sa.String(120), nullable=True),
        sa.Column("image_url", sa.String(500), nullable=True),
        sa.Column("official_source", sa.String(200), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_posts_app_author_id", "posts_app", ["author_id"])
    op.create_index("ix_posts_app_category", "posts_app", ["category"])
    op.create_index("ix_posts_app_created_at", "posts_app", ["created_at"])

    op.create_table(
        "comments_app",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column(
            "post_id",
            sa.String(36),
            sa.ForeignKey("posts_app.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "author_id",
            sa.String(36),
            sa.ForeignKey("users_app.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "parent_id",
            sa.String(36),
            sa.ForeignKey("comments_app.id", ondelete="CASCADE"),
            nullable=True,
        ),
        sa.Column("body", sa.Text(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_comments_app_post_id", "comments_app", ["post_id"])
    op.create_index("ix_comments_app_author_id", "comments_app", ["author_id"])

    op.create_table(
        "likes_app",
        sa.Column(
            "post_id",
            sa.String(36),
            sa.ForeignKey("posts_app.id", ondelete="CASCADE"),
            primary_key=True,
        ),
        sa.Column(
            "user_id",
            sa.String(36),
            sa.ForeignKey("users_app.id", ondelete="CASCADE"),
            primary_key=True,
        ),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_table(
        "saved_posts_app",
        sa.Column(
            "post_id",
            sa.String(36),
            sa.ForeignKey("posts_app.id", ondelete="CASCADE"),
            primary_key=True,
        ),
        sa.Column(
            "user_id",
            sa.String(36),
            sa.ForeignKey("users_app.id", ondelete="CASCADE"),
            primary_key=True,
        ),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_table(
        "follows_app",
        sa.Column(
            "follower_id",
            sa.String(36),
            sa.ForeignKey("users_app.id", ondelete="CASCADE"),
            primary_key=True,
        ),
        sa.Column(
            "followed_id",
            sa.String(36),
            sa.ForeignKey("users_app.id", ondelete="CASCADE"),
            primary_key=True,
        ),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.UniqueConstraint("follower_id", "followed_id", name="uq_follow_pair"),
    )


def downgrade() -> None:
    op.drop_table("follows_app")
    op.drop_table("saved_posts_app")
    op.drop_table("likes_app")
    op.drop_table("comments_app")
    op.drop_table("posts_app")
