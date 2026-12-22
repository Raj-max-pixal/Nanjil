import os
import subprocess
import sys
from datetime import UTC, datetime

import pytest
from sqlalchemy import create_engine, func, select
from sqlalchemy.orm import Session

from app.models import CommentRecord, PostRecord, SpotPhotoRecord, UserRecord
from app.prepare_shared_database import MARKER, _engine, _migrate, clean_url, move_data


@pytest.fixture()
def urls(tmp_path):
    # TEST_OLD_URL and TEST_NEW_URL run the same checks on real Postgres.
    return (os.getenv("TEST_OLD_URL") or f"sqlite:///{tmp_path}/old.db",
            os.getenv("TEST_NEW_URL") or f"sqlite:///{tmp_path}/new.db")


def fill(url):
    _migrate(url)
    with Session(_engine(url)) as s:
        s.add(UserRecord(id="u1", username="raj", full_name="ராஜ்", password_hash="hash", roles=["citizen"], badge="none", locality="Nagercoil"))
        s.flush()
        s.add(PostRecord(id="p1", author_id="u1", category="Tourism", body="Hello", created_at=datetime.now(UTC)))
        s.flush()
        # The reply sorts before its parent, which a naive copy would get wrong.
        s.add(CommentRecord(id="z-parent", post_id="p1", author_id="u1", body="first"))
        s.flush()
        s.add(CommentRecord(id="a-reply", post_id="p1", author_id="u1", body="reply", parent_id="z-parent"))
        for i in range(23):
            s.add(SpotPhotoRecord(id=f"ph{i:02}", user_id="u1", spot_id="kalikesam", name="ராஜ்", image=bytes([i]) * 5000, thumb=b"\x00\xff", size_bytes=5002, status="approved"))
        s.commit()


def test_everything_is_copied_once(urls):
    old, new = urls
    fill(old)
    copied = move_data(old, new)
    assert copied["users_app"] == 1 and copied["comments_app"] == 2 and copied["spot_photos"] == 23
    with Session(_engine(new)) as s:
        user = s.get(UserRecord, "u1")
        assert user.full_name == "ராஜ்" and user.roles == ["citizen"] and user.password_hash == "hash"
        assert s.get(SpotPhotoRecord, "ph07").image == b"\x07" * 5000
        assert s.get(CommentRecord, "a-reply").parent_id == "z-parent"
        user.full_name = "Changed later"
        s.commit()
    # A second start must neither copy again nor touch the old database.
    assert move_data("sqlite:////nonexistent/old.db", new) == {}
    with Session(_engine(new)) as s:
        assert s.get(UserRecord, "u1").full_name == "Changed later"
        assert s.scalar(select(func.count()).select_from(SpotPhotoRecord)) == 23


def test_refuses_a_database_that_already_has_data(tmp_path):
    old, new = f"sqlite:///{tmp_path}/a.db", f"sqlite:///{tmp_path}/b.db"
    fill(old)
    fill(new)
    with pytest.raises(RuntimeError, match="not empty"):
        move_data(old, new)
    from sqlalchemy import inspect
    assert not inspect(create_engine(new)).has_table(MARKER)


def test_command_prints_only_the_url(tmp_path):
    old, new = f"sqlite:///{tmp_path}/a.db", f"sqlite:///{tmp_path}/b.db"
    fill(old)
    for _ in range(2):
        run = subprocess.run([sys.executable, "-m", "app.prepare_shared_database"], capture_output=True, text=True,
                             env={**os.environ, "DATABASE_URL": old, "NEW_DATABASE_URL": new})
        assert run.returncode == 0, run.stderr
        assert run.stdout == new


def test_accepts_common_ways_of_pasting_the_address():
    url = "postgresql://o:p%40ss@h.neon.tech/neondb?sslmode=require&channel_binding=require"
    for pasted in (url, f" {url}\n", f"psql '{url}'", f'"{url}"', f"DATABASE_URL='{url}'"):
        assert clean_url(pasted) == url
    assert clean_url("") == ""
    for bad in ("my secret", "postgresql://o:************@h/neondb"):
        with pytest.raises(SystemExit) as error:
            clean_url(bad)
        assert "secret" not in str(error.value)
