from sqlalchemy import create_engine
from sqlalchemy.orm import Session

from app.db import Base
from app.repositories import CommunityRepository
from app.schemas import CommentCreate, PostCreate
from app.security import seed_identity


def test_persistent_community_interactions():
    engine = create_engine("sqlite:///:memory:")
    Base.metadata.create_all(engine)
    with Session(engine, expire_on_commit=False) as session:
        seed_identity(session)
        repository = CommunityRepository(session)
        post = repository.create_post(
            "u-maria",
            PostCreate(
                body="Community clean-up starts at 7 AM on Saturday.",
                category="Community",
                location="Nagercoil",
            ),
        )
        assert repository.list_posts()[0].id == post.id

        comment = repository.add_comment(
            post.id,
            "u-arun",
            CommentCreate(body="I will join with two volunteers."),
        )
        assert comment.author.username == "arun_civic"
        assert len(repository.list_comments(post.id)) == 1
        assert repository.list_posts()[0].comments == 1

        liked = repository.toggle_like(post.id, "u-arun")
        assert liked.active is True and liked.count == 1
        unliked = repository.toggle_like(post.id, "u-arun")
        assert unliked.active is False and unliked.count == 0

        saved = repository.toggle_save(post.id, "u-arun")
        assert saved.active is True and saved.count == 1
        repository.toggle_like(post.id, "u-arun")
        repository.toggle_follow("u-arun", "u-maria")
        viewer_post = repository.list_posts(viewer_id="u-arun")[0]
        assert viewer_post.liked_by_viewer is True
        assert viewer_post.saved_by_viewer is True
        assert viewer_post.author_followed_by_viewer is True
        assert repository.list_posts(tab="following", viewer_id="u-arun")[0].id == post.id
        followed = repository.toggle_follow("u-maria", "u-official")
        assert followed.following is True
    engine.dispose()
