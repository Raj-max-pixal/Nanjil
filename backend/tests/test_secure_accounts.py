from sqlalchemy import create_engine
from sqlalchemy.orm import Session

from app.db import Base
from app.security import authenticate, secure_accounts, seed_identity


def make(monkeypatch, **env):
    for key, value in env.items():
        monkeypatch.setenv(key, value)
    engine = create_engine("sqlite:///:memory:")
    Base.metadata.create_all(engine)
    return Session(engine, expire_on_commit=False)


def test_admin_password_env_replaces_published_demo_password(monkeypatch):
    with make(monkeypatch, SEED_DEMO_DATA="false", ADMIN_PASSWORD="a-long-private-secret") as session:
        seed_identity(session)  # older database that already has the demo admin
        assert authenticate(session, "admin", "Admin@123")
        secure_accounts(session)
        assert authenticate(session, "admin", "Admin@123") is None
        assert authenticate(session, "admin", "a-long-private-secret")
        assert authenticate(session, "maria", "Citizen@123") is None


def test_fresh_database_gets_admin_from_env_only(monkeypatch):
    with make(monkeypatch, SEED_DEMO_DATA="false", ADMIN_PASSWORD="another-private-secret") as session:
        secure_accounts(session)
        assert authenticate(session, "admin", "another-private-secret")
        assert authenticate(session, "admin", "Admin@123") is None


def test_short_admin_password_is_refused(monkeypatch):
    import pytest
    with make(monkeypatch, ADMIN_PASSWORD="short") as session:
        with pytest.raises(RuntimeError):
            secure_accounts(session)


def test_demo_mode_leaves_demo_accounts_alone(monkeypatch):
    monkeypatch.delenv("ADMIN_PASSWORD", raising=False)
    with make(monkeypatch, SEED_DEMO_DATA="true") as session:
        seed_identity(session)
        secure_accounts(session)
        assert authenticate(session, "maria", "Citizen@123")
