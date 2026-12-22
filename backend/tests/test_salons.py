from datetime import datetime, timedelta

import pytest

from app import salons
from app.models import SalonBookingRecord
from app.db import get_session
from app.main import app
from tests.test_city_people import client, login  # noqa: F401
from tests.test_spot_photos import picture

API = "/api/v1"
NOW = datetime(2026, 12, 23, 9, 50)  # a Wednesday
WEEK = [["10:00", "13:00"]] * 6 + [None]
EDIT = {"address": "12 Court Road", "phone": "+91 94455 19644", "serves": "all", "hours": WEEK, "taking_bookings": True,
        "services": [{"name": "Haircut", "price": 200, "minutes": 30}, {"name": "Colour", "price": 1500, "minutes": 90}]}
PERSON = {"name": "Maria", "phone": "9876543210"}


@pytest.fixture(autouse=True)
def clock(monkeypatch):
    monkeypatch.setattr(salons, "now_ist", lambda: NOW)


@pytest.fixture()
def db(client):  # noqa: F811
    session = next(app.dependency_overrides[get_session]())
    salons.seed_salons(session)
    return session


@pytest.fixture()
def people(client, db):  # noqa: F811
    client.post(f"{API}/auth/register", json={"username": "owner1", "full_name": "Kumar Owner", "password": "long-enough-1", "locality": "Nagercoil"})
    return login(client, "owner1", "long-enough-1"), login(client, "maria", "Citizen@123"), login(client, "admin", "Admin@123")


@pytest.fixture()
def shop(client, people):  # noqa: F811
    """A listed salon whose owner has joined and set it up."""
    owner, _, admin = people
    claim = client.post(f"{API}/salons/jees-nagercoil/claim", json={"phone": "9876500000", "message": "I run this shop."}, headers=owner)
    assert claim.status_code == 201, claim.text
    assert client.put(f"{API}/salons/jees-nagercoil", json=EDIT, headers=owner).status_code == 403
    assert client.post(f"{API}/admin/salon-claims/{claim.json()['id']}/decision", json={"approve": True}, headers=owner).status_code == 403
    assert client.post(f"{API}/admin/salon-claims/{claim.json()['id']}/decision", json={"approve": True}, headers=admin).status_code == 204
    saved = client.put(f"{API}/salons/jees-nagercoil", json=EDIT, headers=owner)
    assert saved.status_code == 200, saved.text
    return saved.json()


def book(client, headers, shop, time="10:30", service=0, day="2026-12-24"):  # noqa: F811
    return client.post(f"{API}/salons/{shop['id']}/bookings", headers=headers,
                       json={"service_id": shop["services"][service]["id"], "day": day, "time": time, **PERSON})


def test_listed_salons_make_no_claims_about_ratings_or_prices(client, db):  # noqa: F811
    rows = client.get(f"{API}/salons").json()
    assert len(rows) == 16
    assert all(r["rating"] == 0 and r["from_price"] is None and not r["bookable"] for r in rows)
    assert all(r["phone"] == "" or salons.clean_phone(r["phone"]) == r["phone"] for r in rows)
    one = client.get(f"{API}/salons/naturals-kp-road").json()
    assert one["hours"][0] == ["09:00", "21:00"] and not one["joined"] and not one["is_owner"]


def test_a_salon_without_an_owner_cannot_be_booked(client, people):  # noqa: F811
    r = client.post(f"{API}/salons/jees-nagercoil/bookings", headers=people[1],
                    json={"service_id": "x", "day": "2026-12-24", "time": "10:00", **PERSON})
    assert r.status_code == 409 and r.json()["detail"]["code"] == "not_bookable"


def test_restarting_keeps_what_the_owner_wrote(client, shop, db):  # noqa: F811
    db.expire_all()
    salons.seed_salons(db)
    r = client.get(f"{API}/salons/jees-nagercoil").json()
    assert r["address"] == "12 Court Road" and r["from_price"] == 200 and r["bookable"] and r["phone"] == "9445519644"


def test_slots_follow_hours_length_notice_and_chairs(client, people, shop):  # noqa: F811
    def slots(service, day):
        r = client.get(f"{API}/salons/{shop['id']}/slots", params={"service_id": shop["services"][service]["id"], "day": day}).json()
        return r["closed"], [s["time"] for s in r["slots"] if s["free"]]

    assert slots(0, "2026-12-24") == (False, ["10:00", "10:30", "11:00", "11:30", "12:00", "12:30"])
    assert slots(1, "2026-12-24")[1][-1] == "11:30"  # 90 minutes must end by closing
    assert slots(0, "2026-12-23")[1][0] == "10:30"  # half an hour's notice
    assert slots(0, "2026-12-27") == (True, [])  # Sunday
    assert slots(0, "2026-12-22") == slots(0, "2027-02-01") == (True, [])

    assert book(client, people[1], shop, "11:00").status_code == 201
    assert "11:00" not in slots(0, "2026-12-24")[1]
    assert slots(1, "2026-12-24")[1] == ["11:30"]  # 10:00 and 10:30 would run into it
    taken = book(client, people[1], shop, "11:00")
    assert taken.status_code == 409 and taken.json()["detail"]["code"] == "slot_taken"
    client.put(f"{API}/salons/{shop['id']}", json={**EDIT, "chairs": 2}, headers=people[0])
    fresh = client.get(f"{API}/salons/{shop['id']}").json()
    assert book(client, people[1], fresh, "11:00").status_code == 201
    assert book(client, people[1], fresh, "11:00").status_code == 409
    assert book(client, people[1], fresh, "11:15").status_code == 409  # not a real slot


def test_booking_journey_and_who_may_change_it(client, people, shop, monkeypatch):  # noqa: F811
    owner, maria, admin = people
    made = book(client, maria, shop).json()
    assert made["status"] == "requested" and made["price"] == 200 and made["salon_phone"] == "9445519644"
    url = f"{API}/salon-bookings/{made['id']}"
    change = lambda who, **body: client.patch(url, json=body, headers=who)  # noqa: E731

    assert change(admin, status="cancelled").status_code == 404
    assert change(maria, status="confirmed").status_code == 409
    assert client.get(f"{API}/salons/{shop['id']}/bookings", headers=maria).status_code == 403
    assert client.get(f"{API}/salons/{shop['id']}/bookings", headers=owner).json()[0]["customer_phone"] == "9876543210"
    assert client.get(f"{API}/salons/mine", headers=owner).json()["salons"][0]["waiting"] == 1
    assert change(owner, status="declined").status_code == 422  # needs a reason
    assert change(owner, status="confirmed").json()["status"] == "confirmed"
    assert change(owner, status="completed").status_code == 409  # not yet
    # A price change does not touch an agreed booking.
    client.put(f"{API}/salons/{shop['id']}", json={**EDIT, "services": [{"name": "Haircut", "price": 900, "minutes": 30}]}, headers=owner)
    assert client.get(f"{API}/salon-bookings", headers=maria).json()[0]["price"] == 200

    monkeypatch.setattr(salons, "now_ist", lambda: NOW + timedelta(days=2))
    assert change(maria, status="cancelled").status_code == 409  # too late
    assert change(owner, status="completed").json()["past"] is True


def test_cancelling_frees_the_chair_and_upcoming_bookings_are_limited(client, people, shop):  # noqa: F811
    maria = people[1]
    first = book(client, maria, shop, "10:00").json()
    client.patch(f"{API}/salon-bookings/{first['id']}", json={"status": "cancelled"}, headers=maria)
    for time in ("10:00", "10:30", "11:00", "11:30"):
        assert book(client, maria, shop, time).status_code == 201
    assert book(client, maria, shop, "12:00").json()["detail"]["code"] == "too_many_bookings"


def test_bad_details_are_refused(client, people, shop):  # noqa: F811
    owner, maria, _ = people
    for change in ({"phone": "12345"}, {"hours": [["18:00", "09:00"]] * 7}, {"hours": WEEK[:5]}, {"services": []}, {"serves": "cats"}):
        assert client.put(f"{API}/salons/{shop['id']}", json={**EDIT, **change}, headers=owner).status_code == 422
    r = client.post(f"{API}/salons/{shop['id']}/bookings", headers=maria,
                    json={"service_id": "x", "day": "2026-12-24", "time": "10:00", "name": "Maria", "phone": "04652290830"})
    assert r.status_code == 422


def test_reviews(client, people, shop, db):  # noqa: F811
    owner, maria, _ = people
    url = f"{API}/salons/{shop['id']}/reviews"
    assert client.post(url, json={"rating": 5}).status_code == 401
    assert client.post(url, json={"rating": 5}, headers=owner).status_code == 403
    client.post(url, json={"rating": 2, "body": "Long wait"}, headers=maria)
    r = client.post(url, json={"rating": 4, "body": " Better now "}, headers=maria).json()
    assert (r["rating"], r["review_count"], r["reviews"][0]["body"], r["reviews"][0]["booked_here"]) == (4, 1, "Better now", False)
    made = book(client, maria, shop).json()
    db.get(SalonBookingRecord, made["id"]).status = "completed"
    db.commit()
    assert client.get(f"{API}/salons/{shop['id']}").json()["reviews"][0]["booked_here"] is True
    assert client.delete(f"{url}/mine", headers=maria).status_code == 204
    assert client.get(f"{API}/salons").json()[0]["review_count"] == 0


def test_new_salon_is_hidden_until_checked(client, people):  # noqa: F811
    owner, maria, admin = people
    made = client.post(f"{API}/salons", headers=owner, json={**EDIT, "name": "Style Zone", "area": "Thuckalay", "latitude": 8.25, "longitude": 77.31})
    assert made.status_code == 201, made.text
    salon = made.json()
    assert salon["status"] == "pending" and not salon["bookable"]
    assert client.get(f"{API}/salons/{salon['id']}").status_code == 404
    assert book(client, maria, salon).status_code == 404
    decision = f"{API}/admin/salons/{salon['id']}/decision"
    assert len(client.get(f"{API}/admin/salons/pending", headers=admin).json()["salons"]) == 1
    assert client.post(decision, json={"approve": False}, headers=admin).status_code == 422
    assert client.post(decision, json={"approve": True}, headers=admin).status_code == 204
    assert book(client, maria, client.get(f"{API}/salons/{salon['id']}").json()).status_code == 201
    assert client.post(decision, json={"approve": False, "review_note": "Not a real shop"}, headers=admin).status_code == 204
    assert client.get(f"{API}/salons/{salon['id']}").status_code == 404


def test_salon_photos_need_approval(client, people, db):  # noqa: F811
    _, maria, admin = people
    send = lambda target: client.post(f"{API}/spot-photos", headers=maria, files={"photo": ("a.jpg", picture(), "image/jpeg")}, data={"spot_id": target, "own_photo": "true"})  # noqa: E731
    assert send("salon:nope").status_code == 422
    photo = send("salon:jees-nagercoil").json()
    assert client.get(f"{API}/salons/jees-nagercoil").json()["photo_ids"] == []
    client.post(f"{API}/admin/spot-photos/{photo['id']}/decision", json={"approve": True}, headers=admin)
    assert client.get(f"{API}/salons/jees-nagercoil").json()["photo_ids"] == [photo["id"]]
    assert client.get(f"{API}/spot-photos").json() == []  # not mixed with tourist photos
