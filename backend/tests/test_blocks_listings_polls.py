from datetime import timedelta

from app.models import JobRecord, utc_now
from tests.test_city_people import client, login  # noqa: F401
from tests.test_salons import API, db, people  # noqa: F401

JOB = {"title": "Shop helper wanted", "company": "Sea Stores", "category": "Part-time", "locality": "Vadasery",
       "pay": "Rs 400 a day", "description": "Evenings, pack and stack goods.", "phone": "9876543210"}
ROOM = {"title": "One room for students", "rental_type": "PG", "locality": "Kottar", "price": "Rs 4000 a month",
        "details": "Water and fan, near the bus stop.", "phone": "98765 43210"}


def me(client, headers):
    return client.get(f"{API}/users/me", headers=headers).json()["id"]


def test_a_job_and_a_room_show_only_after_a_check(client, people):  # noqa: F811
    owner, maria, admin = people
    for path, body, kind in (("work?locality=", JOB, "job"), ("rentals", ROOM, "rental")):
        made = client.post(f"{API}/{path.split('?')[0]}", json=body, headers=owner)
        assert made.status_code == 201, made.text
        lid = made.json()["id"]
        assert lid not in [x["id"] for x in client.get(f"{API}/{path}").json()]
        assert lid in [x["id"] for x in client.get(f"{API}/admin/listings/pending", headers=admin).json()]
        url = f"{API}/admin/listings/{kind}/{lid}/decision"
        assert client.post(url, json={"approve": True}, headers=owner).status_code == 403
        assert client.post(url, json={"approve": True}, headers=admin).status_code == 204
        shown = next(x for x in client.get(f"{API}/{path}").json() if x["id"] == lid)
        assert shown["phone"] == body["phone"] and not shown["is_verified"]
        assert client.delete(f"{API}/listings/{kind}/{lid}", headers=maria).status_code == 404
        assert client.delete(f"{API}/listings/{kind}/{lid}", headers=owner).status_code == 204


def test_only_three_can_wait_and_a_phone_is_needed(client, people):  # noqa: F811
    owner, _, _ = people
    assert client.post(f"{API}/work", json={**JOB, "phone": "call me"}, headers=owner).status_code == 422
    assert client.post(f"{API}/work", json=JOB).status_code == 401
    for _ in range(3):
        assert client.post(f"{API}/work", json=JOB, headers=owner).status_code == 201
    assert client.post(f"{API}/work", json=JOB, headers=owner).status_code == 409


def test_an_old_post_drops_off(client, people, db):  # noqa: F811
    owner, _, admin = people
    lid = client.post(f"{API}/work", json=JOB, headers=owner).json()["id"]
    client.post(f"{API}/admin/listings/job/{lid}/decision", json={"approve": True}, headers=admin)
    record = db.get(JobRecord, lid)
    record.created_at = utc_now() - timedelta(days=61)
    db.commit()
    assert lid not in [x["id"] for x in client.get(f"{API}/work?locality=").json()]


def test_blocking_stops_follows_and_messages(client, people):  # noqa: F811
    owner, maria, _ = people
    a, b = me(client, owner), me(client, maria)
    client.post(f"{API}/users/{b}/follow", headers=owner)
    client.post(f"{API}/users/{a}/follow", headers=maria)
    assert client.post(f"{API}/chat/{b}", json={"body": "hello"}, headers=owner).status_code == 201
    assert client.put(f"{API}/users/{b}/block", headers=owner).status_code == 204
    assert [p["id"] for p in client.get(f"{API}/blocks", headers=owner).json()] == [b]
    assert client.get(f"{API}/friends", headers=maria).json()["friends"] == []
    for url, body in ((f"{API}/chat/{a}", {"body": "hi"}), (f"{API}/users/{a}/follow", None)):
        assert client.post(url, json=body, headers=maria).status_code == 403
    assert client.delete(f"{API}/users/{b}/block", headers=owner).status_code == 204
    assert client.post(f"{API}/users/{a}/follow", headers=maria).status_code == 200


def test_one_vote_each(client, people):  # noqa: F811
    owner, maria, admin = people
    ask = {"question": "Which road needs repair first?", "options": ["Court Road", "Cape Road"], "closes_on": "2099-01-01"}
    assert client.post(f"{API}/admin/polls", json=ask, headers=owner).status_code == 403
    pid = client.post(f"{API}/admin/polls", json=ask, headers=admin).json()["id"]
    assert client.post(f"{API}/polls/{pid}/vote", json={"choice": 3}, headers=owner).status_code == 422
    assert client.post(f"{API}/polls/{pid}/vote", json={"choice": 1}, headers=owner).json()["votes"] == [0, 1]
    assert client.post(f"{API}/polls/{pid}/vote", json={"choice": 0}, headers=owner).status_code == 409
    assert client.get(f"{API}/polls", headers=maria).json()[0]["my_choice"] is None
    assert client.get(f"{API}/polls").json()[0]["votes"] == [0, 1]
    assert client.delete(f"{API}/admin/polls/{pid}", headers=admin).status_code == 204
    assert client.get(f"{API}/polls").json() == []


def test_applying_to_a_job(client, people):  # noqa: F811
    owner, maria, admin = people
    lid = client.post(f"{API}/work", json=JOB, headers=owner).json()["id"]
    ask = {"phone": "9876500000", "note": "I can start on Monday."}
    assert client.post(f"{API}/work/{lid}/apply", json=ask, headers=maria).status_code == 404
    client.post(f"{API}/admin/listings/job/{lid}/decision", json={"approve": True}, headers=admin)
    assert next(j for j in client.get(f"{API}/work?locality=").json() if j["id"] == lid)["takes_applications"]
    assert client.post(f"{API}/work/{lid}/apply", json=ask, headers=owner).status_code == 409
    assert client.post(f"{API}/work/{lid}/apply", json=ask, headers=maria).status_code == 201
    assert client.post(f"{API}/work/{lid}/apply", json=ask, headers=maria).status_code == 409
    got = client.get(f"{API}/applications/received", headers=owner).json()
    assert [a["phone"] for a in got] == ["9876500000"]
    assert client.get(f"{API}/applications/received", headers=maria).json() == []
    url = f"{API}/applications/{lid}/{got[0]['user_id']}"
    assert client.post(url, json={"status": "selected"}, headers=maria).status_code == 404
    assert client.post(url, json={"status": "selected"}, headers=owner).status_code == 200
    assert client.get(f"{API}/applications/mine", headers=maria).json()[0]["status"] == "selected"
    assert client.delete(f"{API}/listings/job/{lid}", headers=owner).status_code == 204
    assert client.get(f"{API}/applications/mine", headers=maria).json() == []
