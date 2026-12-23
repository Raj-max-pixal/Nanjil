import json

import pytest

from tests.test_city_people import client, login  # noqa: F401
from tests.test_salons import API, db, people  # noqa: F401
from tests.test_spot_photos import picture

POST = {"title": "Deep pothole near the bus stand", "category": "Road damage", "locality": "Nagercoil",
        "description": "Two bikes slipped here last week.", "latitude": 8.18341, "longitude": 77.41192}


@pytest.fixture()
def crowd(client, people):  # noqa: F811
    for n in range(3):
        client.post(f"{API}/auth/register", json={"username": f"person{n}", "full_name": f"Person {n}", "password": "long-enough-1", "locality": "Nagercoil"})
    return [login(client, f"person{n}", "long-enough-1") for n in range(3)]


def post(client, who, **extra):  # noqa: F811
    r = client.post(f"{API}/complaints", json={**POST, **extra}, headers=who)
    assert r.status_code == 201, r.text
    return r.json()["id"]


def test_anyone_can_read_support_and_comment(client, people, crowd):  # noqa: F811
    maria, a, b = people[1], crowd[0], crowd[1]
    pid = post(client, maria)
    seen = client.get(f"{API}/problems").json()[0]
    assert seen["name"] is None and "Maria" not in json.dumps(seen) and "reporter_id" not in seen and not seen["mine"]
    assert client.post(f"{API}/problems/{pid}/support").status_code == 401
    client.post(f"{API}/problems/{pid}/support", headers=a)
    assert client.post(f"{API}/problems/{pid}/support", headers=a).json()["supports"] == 1
    assert client.post(f"{API}/problems/{pid}/support", headers=maria).status_code == 409
    said = client.post(f"{API}/problems/{pid}/comments", json={"body": " Same here "}, headers=b).json()
    assert said["comments"] == 1 and said["discussion"][0]["body"] == "Same here" and said["discussion"][0]["name"] == "Person 1"
    alert = client.get(f"{API}/alerts", headers=maria).json()["items"][0]
    assert alert["title"] == "New comment" and alert["go"] == f"problem-{pid}"
    assert client.delete(f"{API}/problems/{pid}/comments/{said['discussion'][0]['id']}", headers=a).status_code == 404
    assert client.delete(f"{API}/problems/{pid}/comments/{said['discussion'][0]['id']}", headers=b).json()["comments"] == 0
    assert client.delete(f"{API}/problems/{pid}/support", headers=a).json()["supports"] == 0
    assert client.get(f"{API}/problems/mine", headers=maria).json()[0]["mine"]


def test_the_name_shows_only_when_asked_and_numbers_are_kept_out(client, people, crowd):  # noqa: F811
    pid = post(client, crowd[0], show_name=True)
    assert client.get(f"{API}/problems/{pid}").json()["name"] == "Person 0"
    for text in ("Call the owner on 98765 43210 now", "ring +91-9876543210 please"):
        assert client.post(f"{API}/complaints", json={**POST, "description": text}, headers=crowd[0]).status_code == 422
        assert client.post(f"{API}/problems/{pid}/comments", json={"body": text}, headers=crowd[1]).status_code == 422
    assert client.post(f"{API}/problems/{pid}/comments", json={"body": "NK-261223-0001, since 23 12 2026"}, headers=crowd[1]).status_code == 201


def test_only_the_poster_marks_it_fixed_and_supporters_hear(client, people, crowd):  # noqa: F811
    pid = post(client, crowd[0])
    client.post(f"{API}/problems/{pid}/support", headers=crowd[1])
    assert client.post(f"{API}/problems/{pid}/fixed", json={"fixed": True}, headers=crowd[1]).status_code == 403
    done = client.post(f"{API}/problems/{pid}/fixed", json={"fixed": True}, headers=crowd[0]).json()
    assert done["status"] == "resolved" and done["official"] is False and done["steps"][0]["status"] == "resolved"
    assert client.post(f"{API}/problems/{pid}/fixed", json={"fixed": True}, headers=crowd[0]).status_code == 409
    assert client.get(f"{API}/alerts", headers=crowd[1]).json()["items"][0]["title"] == "Marked as fixed"
    assert client.post(f"{API}/problems/{pid}/fixed", json={"fixed": False}, headers=crowd[0]).json()["status"] == "reopened"


def test_deleting_erases_everything_and_numbering_goes_on(client, people, crowd):  # noqa: F811
    pid = post(client, crowd[0])
    sent = client.post(f"{API}/spot-photos", headers=crowd[0], files={"photo": ("a.jpg", picture(), "image/jpeg")},
                       data={"spot_id": f"report:{pid}", "caption": "", "own_photo": "true"})
    assert sent.status_code == 201, sent.text
    client.post(f"{API}/problems/{pid}/comments", json={"body": "Me too"}, headers=crowd[1])
    assert client.delete(f"{API}/problems/{pid}", headers=crowd[1]).status_code == 404
    assert client.delete(f"{API}/problems/{pid}", headers=crowd[0]).status_code == 204
    for path in (f"problems/{pid}", f"complaints/{pid}"):
        assert client.get(f"{API}/{path}", headers=crowd[0]).status_code == 404
    assert client.get(f"{API}/problems").json() == client.get(f"{API}/complaints").json() == []
    assert client.get(f"{API}/spot-photos/mine", headers=crowd[0]).json() == []
    post(client, crowd[0])


def test_three_reports_hide_a_post_until_a_moderator_decides(client, people, crowd):  # noqa: F811
    _, maria, admin = people
    pid = post(client, maria)
    flag = lambda who, kind="problem", x=pid: client.post(f"{API}/problem-flags/{kind}/{x}", json={"reason": "misinformation"}, headers=who)  # noqa: E731
    assert flag(maria).status_code == 409
    assert flag(crowd[0]).status_code == 204 and flag(crowd[0]).status_code == 409 and flag(crowd[1]).status_code == 204
    assert len(client.get(f"{API}/problems").json()) == 1
    assert flag(crowd[2]).status_code == 204
    assert client.get(f"{API}/problems").json() == [] and client.get(f"{API}/problems/{pid}", headers=crowd[0]).status_code == 404
    assert client.get(f"{API}/problems/{pid}", headers=maria).json()["hidden"] == "reported"
    assert client.get(f"{API}/admin/problem-flags", headers=crowd[0]).status_code == 403
    waiting = client.get(f"{API}/admin/problem-flags", headers=admin).json()
    assert len(waiting) == 1 and len(waiting[0]["reasons"]) == 3
    decide = lambda kind, x, remove: client.post(f"{API}/admin/problem-flags/{kind}/{x}", json={"remove": remove}, headers=admin)  # noqa: E731
    assert decide("problem", pid, False).status_code == 204
    assert len(client.get(f"{API}/problems").json()) == 1
    said = client.post(f"{API}/problems/{pid}/comments", json={"body": "Rude words"}, headers=crowd[0]).json()["discussion"][0]["id"]
    assert flag(crowd[1], "comment", said).status_code == 204
    assert decide("comment", said, True).status_code == 204
    assert client.get(f"{API}/problems/{pid}").json()["discussion"] == []
    assert client.get(f"{API}/alerts", headers=crowd[0]).json()["items"][0]["title"] == "Post removed"
    assert client.get(f"{API}/admin/problem-flags", headers=admin).json() == []
