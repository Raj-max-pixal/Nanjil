from app import account
from app.models import UserProfileRecord, UserRecord
from sqlalchemy import select
from tests.test_city_people import client, login  # noqa: F401
from tests.test_problems import crowd  # noqa: F401
from tests.test_salons import API, db, people  # noqa: F401
from tests.test_spot_photos import picture


def _me(client, headers):
    return client.get(f"{API}/users/me", headers=headers).json()["id"]


def test_profile_follow_bio_and_picture(client, people, crowd, db):  # noqa: F811
    a, b, _ = crowd
    admin = people[2]
    first, second = _me(client, a), _me(client, b)
    seen = client.get(f"{API}/users/{first}/profile").json()
    assert seen["followers"] == 0 and seen["bio"] == "" and not seen["mine"] and seen["user"]["badge"] == "citizen"
    assert client.post(f"{API}/users/{first}/follow", headers=b).json()["following"]
    assert client.get(f"{API}/users/{first}/profile", headers=b).json()["followed_by_viewer"]
    assert [p["id"] for p in client.get(f"{API}/users/{first}/followers", headers=a).json()] == [second]
    assert client.get(f"{API}/users/{first}/followers").status_code == 401
    assert client.put(f"{API}/users/me/bio", json={"bio": "Food walks in Kottar"}, headers=a).json()["bio"] == "Food walks in Kottar"
    send = lambda who, target: client.post(f"{API}/spot-photos", headers=who, data={"spot_id": target, "own_photo": "true"},
                                           files={"photo": ("me.jpg", picture(), "image/jpeg")})
    assert send(b, f"avatar:{first}").status_code == 422
    photo = send(a, f"avatar:{first}").json()
    assert client.get(f"{API}/users/{first}/profile").json()["avatar_url"] is None
    client.post(f"{API}/admin/spot-photos/{photo['id']}/decision", json={"approve": True}, headers=admin)
    assert photo["id"] in client.get(f"{API}/users/{first}/profile").json()["avatar_url"]
    assert client.get(f"{API}/users/nobody/profile").status_code == 404
    with db as session:
        account.erase(session, first)
        assert session.scalar(select(UserProfileRecord)) is None


def test_only_an_administrator_gives_a_tick(client, people, crowd, db):  # noqa: F811
    a, b, _ = crowd
    admin = people[2]
    ask = {"badge": "creator", "evidence_note": "I post food reviews of Nagercoil every week."}
    made = client.post(f"{API}/verification/requests", json=ask, headers=a)
    assert made.status_code == 201, made.text
    path = f"{API}/admin/verification/requests/{made.json()['id']}/decision"
    assert client.post(path, json={"approve": True}, headers=b).status_code == 403
    assert client.post(path, json={"approve": True}, headers=admin).status_code == 200
    assert client.get(f"{API}/users/{_me(client, a)}/profile").json()["user"]["badge"] == "creator"
