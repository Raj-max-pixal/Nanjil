from datetime import UTC, datetime, timedelta

from app import account
from app.alerts import broadcast
from app.models import AlertRecord, AnnouncementRecord, PhoneRecord
from sqlalchemy import select
from tests.test_city_people import client, login  # noqa: F401
from tests.test_problems import crowd  # noqa: F401
from tests.test_salons import API, db, people  # noqa: F401


def fetch(client, key, after):  # noqa: F811
    return client.get(f"{API}/push/phones/alerts", params={"after": after}, headers={"X-Phone-Key": key})


def test_a_phone_hears_only_its_own_alerts(client, people, crowd, db):  # noqa: F811
    a, b, _ = crowd
    one, two = (client.get(f"{API}/users/me", headers=h).json()["id"] for h in (a, b))
    start = (datetime.now(UTC) - timedelta(minutes=1)).isoformat()
    key = client.post(f"{API}/push/phones", json={}, headers=b).json()["key"]
    guest = client.post(f"{API}/push/phones", json={}).json()["key"]
    assert fetch(client, "x" * 43, start).status_code == 401
    assert fetch(client, key, start).json()["items"] == []
    with db as session:
        assert key not in {r.key_hash for r in session.scalars(select(PhoneRecord))}

    client.post(f"{API}/users/{two}/follow", headers=a)
    client.post(f"{API}/users/{one}/follow", headers=b)
    for text in ("my secret plan", "again"):
        assert client.post(f"{API}/chat/{two}", json={"body": text}, headers=a).status_code == 201
    first = fetch(client, key, start).json()
    # Two quick messages make one alert, and it never shows the words.
    assert sorted(i["go"] for i in first["items"]) == [f"chat-{one}", f"person-{one}"]
    assert "secret" not in str(first)
    later = (datetime.now(UTC) + timedelta(seconds=5)).isoformat()
    assert fetch(client, key, later).json()["items"] == []
    assert fetch(client, guest, start).json()["items"] == []

    with db as session:
        session.add(AnnouncementRecord(id="n1", author_id=one, title="Heavy rain", body="Stay in", severity="warning"))
        session.commit()
        broadcast(session, "Heavy rain", "Stay in")
    assert [i["title"] for i in fetch(client, guest, start).json()["items"]] == ["Heavy rain"]

    # Handing the phone over, or signing out, stops the first person's alerts.
    assert client.post(f"{API}/push/phones", json={"key": key, "language": "ta"}, headers=a).json()["key"] == key
    assert not any(i["go"].startswith("chat-") for i in fetch(client, key, start).json()["items"])
    assert client.post(f"{API}/push/test", headers=a).status_code == 204
    assert client.post(f"{API}/push/phones/remove", json={"key": key}).status_code == 204
    assert fetch(client, key, start).status_code == 401
    assert client.post(f"{API}/push/test", headers=a).status_code == 409


def test_following_again_does_not_alert_twice(client, people, crowd, db):  # noqa: F811
    a, b, _ = crowd
    two = client.get(f"{API}/users/me", headers=b).json()["id"]
    for _ in range(3):
        client.post(f"{API}/users/{two}/follow", headers=a)
    with db as session:
        assert len(session.scalars(select(AlertRecord).where(AlertRecord.user_id == two, AlertRecord.code == "follow")).all()) == 1


def test_deleting_an_account_forgets_its_phone(client, people, crowd, db):  # noqa: F811
    a = crowd[0]
    one = client.get(f"{API}/users/me", headers=a).json()["id"]
    two = client.get(f"{API}/users/me", headers=crowd[1]).json()["id"]
    client.post(f"{API}/push/phones", json={}, headers=a)
    client.post(f"{API}/users/{two}/follow", headers=a)
    with db as session:
        account.erase(session, one)
        assert session.scalar(select(PhoneRecord)) is None
        assert session.scalar(select(AlertRecord).where(AlertRecord.user_id == two)) is None
