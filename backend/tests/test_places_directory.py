import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app import ratelimit
from app.db import Base, get_session
from app.import_osm import import_places, parse_elements
from app.main import app
from app.models import PlaceRecord
from app.places_catalog import classify_osm, nearest_town
from app.security import seed_identity

OVERPASS = {
    "elements": [
        {"type": "node", "id": 1, "lat": 8.1850, "lon": 77.4150, "tags": {"name": "Govt Higher Secondary School", "amenity": "school", "phone": "+91 4652 222222", "website": "https://example.org"}},
        {"type": "way", "id": 2, "center": {"lat": 8.2000, "lon": 77.4300}, "tags": {"name": "District Hospital", "amenity": "hospital", "addr:suburb": "Asaripallam"}},
        {"type": "node", "id": 3, "lat": 8.1900, "lon": 77.4180, "tags": {"amenity": "school"}},                     # unnamed
        {"type": "node", "id": 4, "lat": 8.1900, "lon": 77.4180, "tags": {"name": "Bench", "amenity": "bench"}},     # not a place
        {"type": "node", "id": 5, "lat": 9.5, "lon": 77.4, "tags": {"name": "Far School", "amenity": "school"}},   # outside district
        {"type": "node", "id": 6, "lat": 8.0780, "lon": 77.5551, "tags": {"name": "Sunset Point", "tourism": "viewpoint", "website": "http://insecure.example"}},
    ]
}


@pytest.fixture()
def env(monkeypatch):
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
    client = TestClient(app)
    client.factory = factory
    yield client
    app.dependency_overrides.clear()


def login(client, username="maria", password="Citizen@123"):
    token = client.post("/api/v1/auth/login", json={"username": username, "password": password}).json()["access_token"]
    return {"Authorization": f"Bearer {token}"}


def test_classification_and_town_labels():
    assert classify_osm({"amenity": "school"}) == "Schools"
    assert classify_osm({"shop": "clothes"}) == "Shops"
    assert classify_osm({"shop": "marketplace"}) == "Markets"
    assert classify_osm({"office": "government"}) == "Offices"
    assert classify_osm({"amenity": "bench"}) is None
    assert nearest_town(8.1840, 77.4120) == "Nagercoil"
    assert nearest_town(9.0, 77.4) == "Kanyakumari District"


def test_parse_skips_unusable_elements_and_never_invents_ratings():
    places, skipped = parse_elements(OVERPASS)
    assert skipped == 3
    names = {p["name"] for p in places}
    assert names == {"Govt Higher Secondary School", "District Hospital", "Sunset Point"}
    by_name = {p["name"]: p for p in places}
    assert by_name["District Hospital"]["locality"] == "Asaripallam"
    assert by_name["Govt Higher Secondary School"]["locality"] == "Nagercoil"
    assert by_name["Sunset Point"]["website"] is None  # plain http dropped


def test_import_is_idempotent_and_leaves_other_sources_alone(env):
    with env.factory() as session:
        session.add(PlaceRecord(id="curated-1", name="Curated", category="Places", locality="Nagercoil", summary="x", latitude=8.18, longitude=77.41, osm_ref="n1", source="curated"))
        session.commit()
        first = import_places(session, OVERPASS)
        second = import_places(session, OVERPASS)
        assert first == {"created": 2, "updated": 0, "skipped": 3}   # n1 already claimed by a curated place
        assert second == {"created": 0, "updated": 2, "skipped": 3}
        assert session.get(PlaceRecord, "curated-1").name == "Curated"


def test_public_search_filters_and_near(env):
    with env.factory() as session:
        import_places(session, OVERPASS)
    all_places = env.get("/api/v1/places").json()
    assert len(all_places) == 3
    assert [p["name"] for p in env.get("/api/v1/places", params={"category": "Hospitals"}).json()] == ["District Hospital"]
    assert [p["name"] for p in env.get("/api/v1/places", params={"q": "sunset"}).json()] == ["Sunset Point"]
    assert env.get("/api/v1/places", params={"q": "%"}).json() == []  # wildcard is escaped, not matched
    near = env.get("/api/v1/places", params={"lat": 8.1833, "lng": 77.4119, "radius_km": 5}).json()
    assert [p["name"] for p in near] == ["Govt Higher Secondary School", "District Hospital"]
    assert near[0]["distance_km"] < near[1]["distance_km"] <= 5
    counts = {c["category"]: c["count"] for c in env.get("/api/v1/places/categories").json()}
    assert counts == {"Places": 1, "Schools": 1, "Hospitals": 1}


SUBMISSION = {
    "name": "Anbu Tailors", "category": "Shops", "locality": "Nagercoil",
    "summary": "Ladies and gents tailoring near the bus stand.",
    "latitude": 8.1840, "longitude": 77.4125, "phone": "+91 98765 43210",
    "video_url": "https://www.youtube.com/watch?v=abc123",
}


def test_submission_needs_login_validation_and_admin_approval(env):
    assert env.post("/api/v1/places/submissions", json=SUBMISSION).status_code == 401
    maria = login(env)
    for bad in (
        {**SUBMISSION, "category": "Casinos"},
        {**SUBMISSION, "latitude": 12.9, "longitude": 77.5},           # Bengaluru, outside district
        {**SUBMISSION, "video_url": "javascript:alert(1)"},
        {**SUBMISSION, "website": "http://insecure.example"},
        {**SUBMISSION, "phone": "<script>"},
    ):
        assert env.post("/api/v1/places/submissions", json=bad, headers=maria).status_code == 422
    created = env.post("/api/v1/places/submissions", json=SUBMISSION, headers=maria)
    assert created.status_code == 201 and created.json()["status"] == "pending"
    place_id = created.json()["id"]

    # invisible to the public until approved
    assert env.get("/api/v1/places").json() == []
    assert env.get(f"/api/v1/places/{place_id}").status_code == 404
    assert env.post("/api/v1/places/submissions", json=SUBMISSION, headers=maria).status_code == 409  # duplicate
    assert [p["status"] for p in env.get("/api/v1/places/submissions/mine", headers=maria).json()] == ["pending"]

    # ordinary users cannot review
    assert env.get("/api/v1/admin/places/pending", headers=maria).status_code == 403
    assert env.post(f"/api/v1/admin/places/{place_id}/decision", json={"approve": True}, headers=maria).status_code == 403

    admin = login(env, "admin", "Admin@123")
    assert [p["id"] for p in env.get("/api/v1/admin/places/pending", headers=admin).json()] == [place_id]
    approved = env.post(f"/api/v1/admin/places/{place_id}/decision", json={"approve": True}, headers=admin)
    assert approved.status_code == 200
    assert [p["name"] for p in env.get("/api/v1/places").json()] == ["Anbu Tailors"]
    assert env.post(f"/api/v1/admin/places/{place_id}/decision", json={"approve": True}, headers=admin).status_code == 409
    actions = [e["action"] for e in env.get("/api/v1/admin/audit-log", headers=admin).json()]
    assert "place.approved" in actions


def test_rejection_needs_reason(env):
    maria = login(env)
    place_id = env.post("/api/v1/places/submissions", json=SUBMISSION, headers=maria).json()["id"]
    admin = login(env, "admin", "Admin@123")
    assert env.post(f"/api/v1/admin/places/{place_id}/decision", json={"approve": False}, headers=admin).status_code == 409
    rejected = env.post(f"/api/v1/admin/places/{place_id}/decision", json={"approve": False, "review_note": "Not a real business"}, headers=admin)
    assert rejected.json()["status"] == "rejected"
    mine = env.get("/api/v1/places/submissions/mine", headers=maria).json()
    assert mine[0]["status"] == "rejected" and mine[0]["review_note"] == "Not a real business"
    assert env.get("/api/v1/places").json() == []


def test_admin_can_upload_overpass_import_but_citizens_cannot(env):
    maria, admin = login(env), login(env, "admin", "Admin@123")
    assert env.post("/api/v1/admin/places/import", json=OVERPASS, headers=maria).status_code == 403
    assert env.post("/api/v1/admin/places/import", json={"nope": 1}, headers=admin).status_code == 422
    result = env.post("/api/v1/admin/places/import", json=OVERPASS, headers=admin)
    assert result.status_code == 200 and result.json() == {"created": 3, "updated": 0, "skipped": 3}
    assert len(env.get("/api/v1/places").json()) == 3
    assert "places.imported" in [e["action"] for e in env.get("/api/v1/admin/audit-log", headers=admin).json()]
