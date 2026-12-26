import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, select
from sqlalchemy.orm import Session, sessionmaker
from sqlalchemy.pool import StaticPool

from app import ratelimit
from app.db import Base, get_session
from app.main import app
from app.models import AuditLogRecord, UserRecord
from app.security import seed_identity
from app.store import complaints, places, posts  # noqa: F401


@pytest.fixture()
def client(monkeypatch):
    monkeypatch.setenv("RATE_LIMIT_ENABLED", "true")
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
    test_client = TestClient(app)
    test_client.factory = factory
    yield test_client
    app.dependency_overrides.clear()


def login(client, username, password):
    response = client.post("/api/v1/auth/login", json={"username": username, "password": password})
    assert response.status_code == 200, response.text
    return {"Authorization": f"Bearer {response.json()['access_token']}"}


def register(client, username):
    response = client.post(
        "/api/v1/auth/register",
        json={"username": username, "full_name": "Test User", "password": "Strong@12345", "locality": "Nagercoil"},
    )
    assert response.status_code == 201, response.text
    return {"Authorization": f"Bearer {response.json()['access_token']}"}, response.json()["user"]["id"]


EVIDENCE = "Executive engineer, Nagercoil Municipal Works; staff ID card and letter available."


def test_login_is_rate_limited(client):
    for _ in range(20):
        assert client.post("/api/v1/auth/login", json={"username": "maria", "password": "wrong-password"}).status_code == 401
    blocked = client.post("/api/v1/auth/login", json={"username": "maria", "password": "wrong-password"})
    assert blocked.status_code == 429
    assert int(blocked.headers["Retry-After"]) >= 1


def test_spoofed_forwarded_for_does_not_bypass_limit(client):
    for index in range(20):
        client.post("/api/v1/auth/login", json={"username": "maria", "password": "x" * 9}, headers={"X-Forwarded-For": f"10.0.0.{index}"})
    blocked = client.post("/api/v1/auth/login", json={"username": "maria", "password": "x" * 9}, headers={"X-Forwarded-For": "203.0.113.9"})
    assert blocked.status_code == 429


def test_trusted_edge_header_separates_clients(client, monkeypatch):
    monkeypatch.setenv("CLIENT_IP_HEADER", "true-client-ip")
    for _ in range(20):
        client.post("/api/v1/auth/login", json={"username": "maria", "password": "x" * 9}, headers={"True-Client-IP": "198.51.100.1"})
    assert client.post("/api/v1/auth/login", json={"username": "maria", "password": "x" * 9}, headers={"True-Client-IP": "198.51.100.1"}).status_code == 429
    other = client.post("/api/v1/auth/login", json={"username": "maria", "password": "Citizen@123"}, headers={"True-Client-IP": "198.51.100.2"})
    assert other.status_code == 200


def test_verification_flow_grants_only_what_badge_implies(client):
    citizen, citizen_id = register(client, "ravi_works")
    admin = login(client, "admin", "Admin@123")

    submitted = client.post("/api/v1/verification/requests", json={"badge": "official", "evidence_note": EVIDENCE}, headers=citizen)
    assert submitted.status_code == 201
    # still a plain citizen until reviewed: cannot manage complaints
    assert client.get("/api/v1/admin/metrics", headers=citizen).status_code == 403
    # duplicate pending request refused
    assert client.post("/api/v1/verification/requests", json={"badge": "business", "evidence_note": EVIDENCE}, headers=citizen).status_code == 409
    # a citizen cannot see or decide the review queue
    assert client.get("/api/v1/admin/verification/requests", headers=citizen).status_code == 403
    request_id = submitted.json()["id"]
    assert client.post(f"/api/v1/admin/verification/requests/{request_id}/decision", json={"approve": True}, headers=citizen).status_code == 403

    queue = client.get("/api/v1/admin/verification/requests", headers=admin).json()
    assert [item["id"] for item in queue] == [request_id]
    approved = client.post(f"/api/v1/admin/verification/requests/{request_id}/decision", json={"approve": True}, headers=admin)
    assert approved.status_code == 200 and approved.json()["status"] == "approved"
    me = client.get("/api/v1/users/me", headers=citizen).json()
    assert me["badge"] == "official" and "official" in me["roles"]
    assert client.get("/api/v1/admin/metrics", headers=citizen).status_code == 200
    # decided requests cannot be decided again
    assert client.post(f"/api/v1/admin/verification/requests/{request_id}/decision", json={"approve": False, "review_note": "x"}, headers=admin).status_code == 409

    with client.factory() as session:
        actions = [row.action for row in session.scalars(select(AuditLogRecord))]
    assert "verification.approved" in actions


def test_non_official_badge_adds_no_privileges(client):
    creator, _ = register(client, "reels_nagercoil")
    admin = login(client, "admin", "Admin@123")
    request = client.post("/api/v1/verification/requests", json={"badge": "creator", "evidence_note": EVIDENCE}, headers=creator).json()
    client.post(f"/api/v1/admin/verification/requests/{request['id']}/decision", json={"approve": True}, headers=admin)
    me = client.get("/api/v1/users/me", headers=creator).json()
    assert me["badge"] == "creator" and me["roles"] == ["citizen"]
    assert client.post("/api/v1/announcements", json={"title": "Fake alert", "body": "Flooding in Vadasery tonight"}, headers=creator).status_code == 403


def test_rejection_requires_reason_and_admin_cannot_self_approve(client):
    citizen, citizen_id = register(client, "doubtful_user")
    admin = login(client, "admin", "Admin@123")
    request = client.post("/api/v1/verification/requests", json={"badge": "business", "evidence_note": EVIDENCE}, headers=citizen).json()
    assert client.post(f"/api/v1/admin/verification/requests/{request['id']}/decision", json={"approve": False}, headers=admin).status_code == 409
    rejected = client.post(f"/api/v1/admin/verification/requests/{request['id']}/decision", json={"approve": False, "review_note": "Licence number does not match."}, headers=admin)
    assert rejected.json()["status"] == "rejected"
    assert client.get("/api/v1/users/me", headers=citizen).json()["badge"] == "citizen"

    admin_request = client.post("/api/v1/verification/requests", json={"badge": "professional", "evidence_note": EVIDENCE}, headers=admin).json()
    assert client.post(f"/api/v1/admin/verification/requests/{admin_request['id']}/decision", json={"approve": True}, headers=admin).status_code == 403


def test_reports_are_validated_deduplicated_and_moderated(client):
    reporter, _ = register(client, "concerned_citizen")
    admin = login(client, "admin", "Admin@123")
    author = login(client, "maria", "Citizen@123")
    post_id = client.post("/api/v1/posts", json={"body": "Advance payment needed for this rental", "category": "Rentals"}, headers=author).json()["id"]

    assert client.post("/api/v1/reports", json={"target_type": "post", "target_id": "missing", "reason": "spam"}, headers=reporter).status_code == 404
    assert client.post("/api/v1/reports", json={"target_type": "post", "target_id": post_id, "reason": "spam"}).status_code == 401
    created = client.post("/api/v1/reports", json={"target_type": "post", "target_id": post_id, "reason": "scam", "detail": "Asks for advance payment"}, headers=reporter)
    assert created.status_code == 201
    assert client.post("/api/v1/reports", json={"target_type": "post", "target_id": post_id, "reason": "scam"}, headers=reporter).status_code == 409

    assert client.get("/api/v1/admin/reports", headers=reporter).status_code == 403
    open_reports = client.get("/api/v1/admin/reports", headers=admin).json()
    assert len(open_reports) == 1
    decided = client.post(f"/api/v1/admin/reports/{created.json()['id']}/decision", json={"action_taken": True, "review_note": "Removed"}, headers=admin)
    assert decided.json()["status"] == "actioned"
    assert client.get("/api/v1/admin/reports", headers=admin).json() == []


def test_announcements_require_official_and_expire(client):
    citizen, _ = register(client, "just_a_citizen")
    admin = login(client, "admin", "Admin@123")
    payload = {"title": "Road closure", "body": "Main road closed for repair until Friday.", "severity": "advisory", "locality": "Nagercoil"}
    assert client.post("/api/v1/announcements", json=payload, headers=citizen).status_code == 403
    first = client.post("/api/v1/announcements", json=payload, headers=admin)
    assert first.status_code == 201
    gone = client.post("/api/v1/announcements", json=payload, headers=admin).json()["id"]
    assert client.delete(f"/api/v1/announcements/{gone}", headers=citizen).status_code == 403
    assert client.delete(f"/api/v1/announcements/{gone}", headers=admin).status_code == 204
    assert gone not in [a["id"] for a in client.get("/api/v1/announcements").json()]
    other = {**payload, "title": "Other town notice", "locality": "Colachel"}
    client.post("/api/v1/announcements", json=other, headers=admin)
    listed = client.get("/api/v1/announcements", params={"locality": "Nagercoil"}).json()
    assert [item["title"] for item in listed] == ["Road closure"]
    assert listed[0]["author_badge"] == "official"


def test_audit_log_is_admin_only_and_records_complaint_changes(client):
    citizen, _ = register(client, "audit_probe")
    admin = login(client, "admin", "Admin@123")
    assert client.get("/api/v1/admin/audit-log", headers=citizen).status_code == 403
    complaint = client.post(
        "/api/v1/complaints",
        json={"title": "Broken streetlight near school", "category": "Streetlight", "description": "Light has been off for three nights.", "locality": "Nagercoil"},
        headers=citizen,
    ).json()
    changed = client.patch(f"/api/v1/complaints/{complaint['id']}/status", json={"status": "awaiting_review"}, headers=admin)
    assert changed.status_code == 200, changed.text
    # a citizen cannot change complaint status, and nothing is audited for the attempt
    assert client.patch(f"/api/v1/complaints/{complaint['id']}/status", json={"status": "verified"}, headers=citizen).status_code == 403
    entries = client.get("/api/v1/admin/audit-log", headers=admin).json()
    assert [e["action"] for e in entries] == ["complaint.status_changed"]
    assert entries[0]["actor_username"] == "admin"
    assert entries[0]["detail"]["to"] == "awaiting_review"


def test_metrics_reflect_real_data(client):
    admin = login(client, "admin", "Admin@123")
    metrics = client.get("/api/v1/admin/metrics", headers=admin).json()
    with client.factory() as session:
        users = len(session.scalars(select(UserRecord)).all())
    assert metrics["active_users"] == users
    assert metrics["pending_verifications"] == 0
    assert 0 <= metrics["resolution_rate"] <= 100
    citizen, _ = register(client, "fresh_face")
    client.post("/api/v1/verification/requests", json={"badge": "business", "evidence_note": EVIDENCE}, headers=citizen)
    after = client.get("/api/v1/admin/metrics", headers=admin).json()
    assert after["pending_verifications"] == 1 and after["active_users"] == users + 1
