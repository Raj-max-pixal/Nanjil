import json
from datetime import timedelta

from sqlalchemy import select

from app import account, board, salons
from app.models import (
    BoardPostRecord, BoardReplyRecord, CityPersonRecord, ComplaintRecord, SalonBookingRecord, SalonRecord, SalonReviewRecord, SpotPhotoRecord, UserRecord,
)
from app.salons import now_ist
from tests.test_city_people import client, login  # noqa: F401
from tests.test_problems import crowd, post as report  # noqa: F401
from tests.test_salons import API, book, db, people, shop  # noqa: F401
from tests.test_spot_photos import picture

TODAY = now_ist().date()
LOST = {"kind": "lost", "category": "wallet", "title": "Brown leather wallet", "details": "Lost near the temple car.",
        "town": "Suchindram", "place": "East car street", "day": str(TODAY)}
BLOOD = {"kind": "blood", "blood_group": "B+", "units": 2, "town": "Nagercoil", "place": "Government hospital, Asaripallam",
         "day": str(TODAY + timedelta(days=1)), "phone": "98765 00001"}


def add(client, who, base, **extra):  # noqa: F811
    r = client.post(f"{API}/board", json={**base, **extra}, headers=who)
    assert r.status_code == 201, r.text
    return r.json()


def test_answers_to_lost_things_stay_private(client, people, crowd):  # noqa: F811
    a, b, c = crowd
    pid = add(client, a, LOST)["id"]
    assert client.get(f"{API}/board").json()[0]["title"] == LOST["title"]
    assert client.post(f"{API}/board/{pid}/reply", json={"note": "I have it with me", "phone": "9876500002"}).status_code == 401
    assert client.post(f"{API}/board/{pid}/reply", json={"note": "Hi", "phone": "9876500002"}, headers=b).status_code == 422
    sent = client.post(f"{API}/board/{pid}/reply", json={"note": "Found it by the tank", "phone": "9876500002"}, headers=b).json()
    assert sent["replied"] and sent["answers"] == [] and sent["contact_phone"] == ""
    for who in ({}, c):
        assert "9876500002" not in client.get(f"{API}/board/{pid}", headers=who).text
    mine = client.get(f"{API}/board/{pid}", headers=a).json()
    assert mine["answers"][0]["phone"] == "9876500002" and mine["answers"][0]["name"] == "Person 1"
    assert client.get(f"{API}/alerts", headers=a).json()["items"][0]["go"] == f"board-{pid}"
    assert client.post(f"{API}/board/{pid}/close", headers=b).status_code == 403
    done = client.post(f"{API}/board/{pid}/close", headers=a).json()
    assert done["closed"] and done["answers"] == [] and client.get(f"{API}/board").json() == []
    assert client.post(f"{API}/board/{pid}/reply", json={"note": "Is it still there?", "phone": "9876500002"}, headers=c).status_code == 409
    assert client.get(f"{API}/alerts", headers=b).json()["items"][0]["title"] == "Closed"


def test_blood_requests_alert_only_matching_donors(client, people, crowd):  # noqa: F811
    a, b, c = crowd
    assert client.put(f"{API}/blood-donor", json={"blood_group": "B+", "adult": False}, headers=b).status_code == 422
    client.put(f"{API}/blood-donor", json={"blood_group": "B+", "adult": True}, headers=b)
    client.put(f"{API}/blood-donor", json={"blood_group": "O+", "adult": True}, headers=c)
    made = add(client, a, BLOOD)
    pid = made["id"]
    assert made["alerted"] == 1
    assert client.get(f"{API}/alerts", headers=b).json()["items"][0]["title"] == "Blood needed"
    assert client.get(f"{API}/alerts", headers=c).json()["items"] == []
    assert client.get(f"{API}/board").json() == []
    public = client.get(f"{API}/board?kind=blood")
    assert "9876500001" not in public.text and "Person 0" not in public.text and public.json()[0]["units"] == 2
    seen = client.get(f"{API}/board/{pid}", headers=b).json()
    assert seen["contact_phone"] == "" and seen["alerted"] is None
    offered = client.post(f"{API}/board/{pid}/reply", json={"phone": "9876500003"}, headers=b).json()
    assert offered["contact_phone"] == "9876500001" and offered["contact_name"] == "Person 0"
    assert client.delete(f"{API}/board/{pid}/reply", headers=b).json()["contact_phone"] == ""
    assert client.delete(f"{API}/blood-donor", headers=b).json()["blood_group"] is None
    add(client, a, BLOOD)
    assert client.post(f"{API}/board", json=BLOOD, headers=a).status_code == 409


def test_wrong_posts_are_refused(client, people, crowd):  # noqa: F811
    for bad in ({**LOST, "details": "Call 98765 43210"}, {**LOST, "details": "Aadhaar 1234 5678 9012"}, {**LOST, "category": ""},
                {**LOST, "day": str(TODAY + timedelta(days=1))}, {**BLOOD, "phone": ""}, {**BLOOD, "units": 0},
                {**BLOOD, "blood_group": None}, {**BLOOD, "day": str(TODAY - timedelta(days=1))}, {**BLOOD, "day": str(TODAY + timedelta(days=20))}):
        assert client.post(f"{API}/board", json=bad, headers=crowd[0]).status_code == 422, bad


def test_reports_hide_and_moderators_decide(client, people, crowd):  # noqa: F811
    _, maria, admin = people
    pid = add(client, maria, LOST)["id"]
    for who in crowd:
        assert client.post(f"{API}/board/{pid}/flag", json={"reason": "spam"}, headers=who).status_code == 204
    assert client.get(f"{API}/board/{pid}").status_code == 404
    assert client.get(f"{API}/admin/board-flags", headers=maria).status_code == 403
    row = client.get(f"{API}/admin/board-flags", headers=admin).json()[0]
    assert row["reasons"] == ["spam"] * 3
    client.post(f"{API}/admin/board-flags/{pid}", json={"remove": False}, headers=admin)
    assert client.get(f"{API}/board/{pid}").status_code == 200
    client.post(f"{API}/admin/board-flags/{pid}", json={"remove": True}, headers=admin)
    assert client.get(f"{API}/board/{pid}").status_code == 404


def test_old_posts_and_numbers_are_erased(client, db, people, crowd):  # noqa: F811
    pid = add(client, crowd[0], BLOOD)["id"]
    client.post(f"{API}/board/{pid}/reply", json={"phone": "9876500003"}, headers=crowd[1])
    db.get(BoardPostRecord, pid).day = TODAY - timedelta(days=5)
    db.commit()
    assert client.get(f"{API}/board?kind=blood").json() == [] and client.get(f"{API}/board/{pid}").json()["ended"]
    db.get(BoardPostRecord, pid).day = TODAY - timedelta(days=40)
    db.commit()
    board.purge(db)
    assert db.scalars(select(BoardPostRecord)).all() == [] and db.scalars(select(BoardReplyRecord)).all() == []


def leave(client, who, **body):  # noqa: F811
    return client.post(f"{API}/users/me/deletion", json=body, headers=who)


def test_deleting_an_account_takes_everything(client, db, people, crowd):  # noqa: F811
    _, maria, admin = people
    a, b, _ = crowd
    me = db.scalar(select(UserRecord).where(UserRecord.username == "person0")).id
    lost = add(client, a, LOST)["id"]
    problem = report(client, a, show_name=True)
    client.post(f"{API}/problems/{problem}/comments", json={"body": "Mine too"}, headers=b)
    assert client.post(f"{API}/spot-photos", data={"spot_id": f"board:{lost}", "own_photo": "true"},
                       files={"photo": ("a.jpg", picture(), "image/jpeg")}, headers=a).status_code == 201
    client.put(f"{API}/blood-donor", json={"blood_group": "A+", "adult": True}, headers=a)
    assert client.get(f"{API}/users/me/deletion", headers=a).json() == {"needs_password": True, "open_bookings": 0, "staff": False}
    assert leave(client, a, username="person1", password="long-enough-1").status_code == 422
    assert leave(client, a, username="person0", password="wrong").status_code == 403
    assert leave(client, admin, username="admin", password="Admin@123").status_code == 409
    assert leave(client, a, username="@Person0", password="long-enough-1").status_code == 204
    db.expire_all()
    assert client.get(f"{API}/users/me", headers=a).status_code == 401
    assert client.post(f"{API}/auth/login", json={"username": "person0", "password": "long-enough-1"}).status_code == 401
    assert client.get(f"{API}/problems").json() == [] and client.get(f"{API}/board").json() == []
    assert db.get(ComplaintRecord, problem).reporter_id is None and db.get(ComplaintRecord, problem).title == "Removed"
    for model in (SpotPhotoRecord, CityPersonRecord):
        assert db.scalars(select(model).where(model.user_id == me)).all() == []
    assert "Person 0" not in json.dumps(client.get(f"{API}/feed").json())


def test_a_listed_shop_goes_back_to_its_listing(client, db, people, shop, monkeypatch):  # noqa: F811
    from tests.test_salons import NOW
    monkeypatch.setattr(salons, "now_ist", lambda: NOW)
    monkeypatch.setattr(account, "now_ist", salons.now_ist)
    owner, maria, _ = people
    booking = book(client, maria, shop)
    assert booking.status_code == 201, booking.text
    assert leave(client, owner, username="owner1", password="long-enough-1").status_code == 409
    assert leave(client, maria, username="maria", password="Citizen@123").status_code == 409
    db.get(SalonBookingRecord, booking.json()["id"]).status = "cancelled"
    db.commit()
    db.add(SalonReviewRecord(salon_id="jees-nagercoil", author_id=db.get(SalonBookingRecord, booking.json()["id"]).customer_id, rating=2))
    db.commit()
    assert leave(client, owner, username="owner1", password="long-enough-1").status_code == 204
    db.expire_all()
    assert len(db.scalars(select(SalonReviewRecord)).all()) == 1
    back = db.get(SalonRecord, "jees-nagercoil")
    assert back.owner_id is None and not back.taking_bookings and back.status == "approved"
