from datetime import UTC, datetime, timedelta

from app import account
from app.models import ChatMessageRecord, PresenceRecord
from sqlalchemy import select
from tests.test_city_people import client, login  # noqa: F401
from tests.test_problems import crowd  # noqa: F401
from tests.test_salons import API, db, people  # noqa: F401


def test_only_friends_can_message_or_be_seen(client, people, crowd, db):  # noqa: F811
    a, b, c = crowd
    first, second = (client.get(f"{API}/users/me", headers=h).json() for h in (a, b))
    one, two = first["id"], second["id"]
    assert client.get(f"{API}/people/@{second['username']}", headers=a).json()["id"] == two
    client.post(f"{API}/users/{two}/follow", headers=a)
    # Following one way is not enough.
    assert client.post(f"{API}/chat/{two}", json={"body": "hi"}, headers=a).status_code == 403
    client.post(f"{API}/users/{one}/follow", headers=b)
    assert client.post(f"{API}/chat/{two}", json={"body": "  "}, headers=a).status_code == 422
    assert client.post(f"{API}/chat/{two}", json={"body": "hi"}, headers=a).status_code == 201
    assert client.post(f"{API}/chat/{two}", json={"lat": 8.08, "lng": 77.55}, headers=a).status_code == 201
    friend = client.get(f"{API}/friends", headers=b).json()["friends"][0]
    assert friend["unread"] == 2 and friend["lat"] is None
    assert [m["mine"] for m in client.get(f"{API}/chat/{one}", headers=b).json()] == [False, False]
    assert client.get(f"{API}/friends", headers=b).json()["friends"][0]["unread"] == 0
    assert client.get(f"{API}/chat/{one}", headers=c).status_code == 403

    assert client.put(f"{API}/me/presence", json={"lat": 8.0812345, "lng": 77.55, "going_to": " Beach "}, headers=a).status_code == 204
    assert client.get(f"{API}/friends", headers=a).json()["sharing"]
    assert client.get(f"{API}/friends", headers=b).json()["friends"][0]["lat"] == 8.0812
    assert client.get(f"{API}/friends", headers=b).json()["friends"][0]["going_to"] == "Beach"
    assert client.get(f"{API}/friends", headers=c).json()["friends"] == []
    with db as session:
        session.get(PresenceRecord, one).updated_at = datetime.now(UTC) - timedelta(hours=2)
        session.commit()
    assert client.get(f"{API}/friends", headers=b).json()["friends"][0]["lat"] is None
    client.put(f"{API}/me/presence", json={"lat": 8.08, "lng": 77.55}, headers=a)
    assert client.delete(f"{API}/me/presence", headers=a).status_code == 204
    assert client.get(f"{API}/friends", headers=b).json()["friends"][0]["lat"] is None
    # Unfollowing ends it.
    client.post(f"{API}/users/{one}/follow", headers=b)
    assert client.post(f"{API}/chat/{two}", json={"body": "hi"}, headers=a).status_code == 403
    with db as session:
        account.erase(session, one)
        assert session.scalar(select(ChatMessageRecord)) is None
