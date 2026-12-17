import math

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app import ratelimit
from app.city import pin_position
from app.db import Base, get_session
from app.main import app
from app.places_catalog import TOWNS, distance_km
from app.security import seed_identity


@pytest.fixture()
def client():
    engine = create_engine("sqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool)
    Base.metadata.create_all(engine)
    factory = sessionmaker(engine, expire_on_commit=False)
    with factory() as session:
        seed_identity(session)

    def override():
        with factory() as session:
            yield session

    app.dependency_overrides[get_session] = override
    for limiter in ratelimit.ALL_LIMITERS:
        limiter.reset()
    yield TestClient(app)
    app.dependency_overrides.clear()


def login(client, username, password):
    token = client.post("/api/v1/auth/login", json={"username": username, "password": password}).json()["access_token"]
    return {"Authorization": f"Bearer {token}"}


PAYLOAD = {"headline": "Product designer", "building": "A bus-timing app for Nagercoil", "town": "Nagercoil", "link": "https://example.org/me"}


def test_pin_is_near_town_but_never_exact_and_is_stable():
    for town in TOWNS:
        lat, lon = pin_position("user-1", town)
        gap_m = distance_km(lat, lon, *TOWNS[town]) * 1000
        assert 100 <= gap_m <= 760, (town, gap_m)
        assert pin_position("user-1", town) == (lat, lon)
    assert pin_position("user-1", "Nagercoil") != pin_position("user-2", "Nagercoil")


def test_pin_stays_hidden_until_approved_then_shows_publicly(client):
    maria = login(client, "maria", "Citizen@123")
    put = client.put("/api/v1/city/people/mine", json=PAYLOAD, headers=maria)
    assert put.status_code == 200
    assert put.json()["status"] == "pending"
    assert client.get("/api/v1/city/people").json() == []

    admin = login(client, "admin", "Admin@123")
    pending = client.get("/api/v1/admin/city/people/pending", headers=admin).json()
    assert len(pending) == 1
    decided = client.post(f"/api/v1/admin/city/people/{pending[0]['id']}/decision", json={"approve": True}, headers=admin)
    assert decided.status_code == 200

    public = client.get("/api/v1/city/people").json()
    assert len(public) == 1 and public[0]["headline"] == "Product designer"
    assert public[0]["town"] == "Nagercoil" and public[0]["link"] == "https://example.org/me"
    assert "user_id" not in public[0]


def test_editing_goes_back_to_review_and_one_pin_per_account(client):
    maria = login(client, "maria", "Citizen@123")
    client.put("/api/v1/city/people/mine", json=PAYLOAD, headers=maria)
    admin = login(client, "admin", "Admin@123")
    pid = client.get("/api/v1/admin/city/people/pending", headers=admin).json()[0]["id"]
    client.post(f"/api/v1/admin/city/people/{pid}/decision", json={"approve": True}, headers=admin)

    edited = client.put("/api/v1/city/people/mine", json={**PAYLOAD, "headline": "Design lead"}, headers=maria).json()
    assert edited["id"] == pid and edited["status"] == "pending"
    assert client.get("/api/v1/city/people").json() == []
    assert client.get("/api/v1/city/people/mine", headers=maria).json()["headline"] == "Design lead"


def test_validation_and_auth_and_removal(client):
    assert client.put("/api/v1/city/people/mine", json=PAYLOAD).status_code == 401
    maria = login(client, "maria", "Citizen@123")
    assert client.put("/api/v1/city/people/mine", json={**PAYLOAD, "town": "Atlantis"}, headers=maria).status_code == 422
    assert client.put("/api/v1/city/people/mine", json={**PAYLOAD, "link": "http://insecure.example"}, headers=maria).status_code == 422
    assert client.put("/api/v1/city/people/mine", json={**PAYLOAD, "link": "javascript:alert(1)"}, headers=maria).status_code == 422
    assert client.put("/api/v1/city/people/mine", json={**PAYLOAD, "headline": "x"}, headers=maria).status_code == 422
    client.put("/api/v1/city/people/mine", json=PAYLOAD, headers=maria)
    assert client.delete("/api/v1/city/people/mine", headers=maria).status_code == 204
    assert client.get("/api/v1/city/people/mine", headers=maria).json() is None


def test_rejection_needs_reason_and_citizens_cannot_moderate(client):
    maria = login(client, "maria", "Citizen@123")
    client.put("/api/v1/city/people/mine", json=PAYLOAD, headers=maria)
    assert client.get("/api/v1/admin/city/people/pending", headers=maria).status_code == 403
    admin = login(client, "admin", "Admin@123")
    pid = client.get("/api/v1/admin/city/people/pending", headers=admin).json()[0]["id"]
    assert client.post(f"/api/v1/admin/city/people/{pid}/decision", json={"approve": False}, headers=admin).status_code == 409
    ok = client.post(f"/api/v1/admin/city/people/{pid}/decision", json={"approve": False, "review_note": "Not a real profile"}, headers=admin)
    assert ok.status_code == 200 and ok.json()["status"] == "rejected"
    assert client.post(f"/api/v1/admin/city/people/{pid}/decision", json={"approve": True}, headers=admin).status_code == 409
