import base64
import json
from types import SimpleNamespace

import pytest
import pywebpush
from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives.serialization import Encoding, PublicFormat

from app import alerts, salons
from app.models import PushSubscriptionRecord, SalonRecord
from app.travel_catalog import TRAVEL
from tests.test_city_people import client, login  # noqa: F401
from tests.test_salons import API, PERSON, book, clock, db, people, shop  # noqa: F401
from tests.test_shops import owner_id
from tests.test_spot_photos import picture

ALL_DAY = [["06:00", "22:00"]] * 7
STAY = {"address": "Beach Road, Kanyakumari", "phone": "04652246250", "taking_bookings": True, "hours": ALL_DAY, "services": [
    {"name": "Sea view room", "price": 1800, "unit": "night", "stock": 2, "details": "AC, two beds"},
    {"name": "Sunrise weekend", "price": 5500, "unit": "package", "days": 2, "stock": 1, "details": "Room, breakfast and a boat ticket"}]}
KITCHEN = {"kind": "homefood", "name": "Amma Kitchen", "area": "Vadasery", "latitude": 8.18734, "longitude": 77.43219,
           "address": "7 Secret Street, Vadasery", "phone": "9445511111", "taking_bookings": True, "hours": ALL_DAY,
           "fssai": "12345678901234", "services": [
               {"name": "Fish curry meal", "price": 90, "details": "Rice, seer fish, coconut", "food": "nonveg", "for_day": "2026-12-23", "stock": 5},
               {"name": "Kesari", "price": 30, "details": "Rava, ghee, cashew", "food": "veg", "for_day": "2026-12-24", "stock": 10}]}


@pytest.fixture()
def hotel(client, people, db):  # noqa: F811
    db.get(SalonRecord, "stay-vivekananda-kendra").owner_id = owner_id(client, people[0])
    db.commit()
    r = client.put(f"{API}/salons/stay-vivekananda-kendra", json=STAY, headers=people[0])
    assert r.status_code == 200, r.text
    return r.json()


@pytest.fixture()
def kitchen(client, people):  # noqa: F811
    owner, _, admin = people
    made = client.post(f"{API}/salons", json=KITCHEN, headers=owner)
    assert made.status_code == 201, made.text
    assert client.get(f"{API}/homefood").json() == []
    assert client.post(f"{API}/admin/salons/{made.json()['id']}/decision", json={"approve": True}, headers=admin).status_code == 204
    return client.get(f"{API}/salons/mine", headers=owner).json()["salons"][0]


def rent(client, headers, hotel, start, end, units=1, item=0, **extra):  # noqa: F811
    return client.post(f"{API}/salons/{hotel['id']}/rentals", headers=headers, json={
        "item_id": hotel["services"][item]["id"], "start": start, "end": end, "units": units, "time": "12:00", **PERSON, **extra})


def order(client, headers, kitchen, item=0, n=1, day="2026-12-23"):  # noqa: F811
    return client.post(f"{API}/salons/{kitchen['id']}/orders", headers=headers, json={
        "items": [{"id": kitchen["services"][item]["id"], "quantity": n}], "day": day, "time": "12:30", **PERSON})


def codes(client, headers, language="en"):  # noqa: F811
    return client.get(f"{API}/alerts?language={language}", headers=headers).json()


def test_stays_and_vehicles_are_listed_apart_with_dated_prices(client, db):  # noqa: F811
    stays, rides = client.get(f"{API}/shops?kind=stay").json(), client.get(f"{API}/shops?kind=vehicle").json()
    assert len(stays) == 42 and len(rides) == 5 and len({t["id"] for t in TRAVEL}) == 47
    assert not {"stay", "vehicle", "homefood"} & {s["kind"] for s in client.get(f"{API}/shops").json()}
    assert all(not s["bookable"] and s["rating"] == 0 for s in stays + rides)
    assert all(s["phone"] == "" or salons.clean_phone(s["phone"]) == s["phone"] for s in stays + rides)
    sk = client.get(f"{API}/salons/ride-sk-cars").json()
    assert sk["prices_from"] == "2026-12-23" and sk["services"][0]["price"] == 1500 and sk["services"][0]["unit"] == "day"
    salons.seed_salons(db)
    assert len(client.get(f"{API}/salons/ride-sk-cars").json()["services"]) == 8


def test_a_room_is_never_booked_twice(client, people, hotel):  # noqa: F811
    owner, maria, _ = people
    assert hotel["prices_from"] is None
    first = rent(client, maria, hotel, "2026-12-26", "2026-12-28", price=1)
    assert first.status_code == 201, first.text
    assert first.json()["price"] == 3600 and first.json()["end_day"] == "2026-12-28"
    assert rent(client, owner, hotel, "2026-12-27", "2026-12-30", units=2).json()["detail"]["code"] == "not_free"
    assert rent(client, owner, hotel, "2026-12-28", "2026-12-30", units=2).status_code == 201  # the first guest has left
    q = f"{API}/salons/{hotel['id']}/quote?item_id={hotel['services'][0]['id']}"
    assert client.get(f"{q}&start=2026-12-26&end=2026-12-27").json() == {"end": "2026-12-27", "days": 1, "price": 1800, "free": 1}
    assert client.get(f"{q}&start=2026-12-26&end=2026-12-29").json()["free"] == 0
    client.patch(f"{API}/salon-bookings/{first.json()['id']}", json={"status": "cancelled"}, headers=maria)
    assert client.get(f"{q}&start=2026-12-26&end=2026-12-27").json()["free"] == 2


def test_packages_have_their_own_length_and_dates_are_checked(client, people, hotel):  # noqa: F811
    _, maria, _ = people
    package = rent(client, maria, hotel, "2026-12-26", "2026-12-26", item=1).json()
    assert package["price"] == 5500 and package["end_day"] == "2026-12-28"
    for start, end in (("2026-12-22", "2026-12-24"), ("2026-12-26", "2026-12-26"), ("2026-12-26", "2027-02-26"), ("2027-12-01", "2027-12-02")):
        assert rent(client, maria, hotel, start, end).json()["detail"]["code"] == "bad_dates"
    bad = {**STAY, "services": [{"name": "Room", "price": 900, "unit": "night"}]}
    assert client.put(f"{API}/salons/{hotel['id']}", json=bad, headers=people[0]).status_code == 422


def test_saving_again_keeps_items_and_their_photos(client, people, hotel):  # noqa: F811
    owner, maria, admin = people
    room = hotel["services"][0]
    send = lambda who: client.post(f"{API}/spot-photos", headers=who, files={"photo": ("a.jpg", picture(), "image/jpeg")},  # noqa: E731
                                   data={"spot_id": f"item:{room['id']}", "caption": "", "own_photo": "true"})
    assert send(maria).status_code == 422
    sent = send(owner)
    assert sent.status_code == 201, sent.text
    assert client.post(f"{API}/admin/spot-photos/{sent.json()['id']}/decision", json={"approve": True}, headers=admin).status_code == 200
    saved = client.put(f"{API}/salons/{hotel['id']}", json={**STAY, "services": [{**room, "price": 2000}]}, headers=owner).json()
    assert [(s["id"], s["price"], s["photo_id"]) for s in saved["services"]] == [(room["id"], 2000, sent.json()["id"])]


def test_a_cooks_home_stays_private_until_they_accept(client, people, kitchen):  # noqa: F811
    owner, maria, _ = people
    dish = client.get(f"{API}/homefood").json()[0]
    public = client.get(f"{API}/salons/{kitchen['id']}", headers=maria).json()
    seen = json.dumps([dish, public, client.get(f"{API}/shops?kind=homefood").json()])
    assert "Secret Street" not in seen and "9445511111" not in seen and "8.18734" not in seen
    assert dish["name"] == "Fish curry meal" and dish["left"] == 5 and public["latitude"] == 8.19
    assert kitchen["address"] == KITCHEN["address"]
    made = order(client, maria, kitchen).json()
    assert "Secret Street" not in json.dumps(made) and made["salon_phone"] == "" and made["latitude"] is None
    client.patch(f"{API}/salon-bookings/{made['id']}", json={"status": "confirmed"}, headers=owner)
    mine = client.get(f"{API}/salon-bookings", headers=maria).json()[0]
    assert mine["address"] == KITCHEN["address"] and mine["salon_phone"] == "9445511111"


def test_portions_run_out_and_come_back(client, people, kitchen):  # noqa: F811
    owner, maria, _ = people
    code = lambda r: r.json()["detail"]["code"]  # noqa: E731
    made = order(client, maria, kitchen, n=4)
    assert made.status_code == 201, made.text
    assert code(order(client, maria, kitchen, n=2)) == "sold_out"
    assert code(order(client, maria, kitchen, item=1)) == "other_day"
    client.patch(f"{API}/salon-bookings/{made.json()['id']}", json={"status": "declined", "reason": "No gas today"}, headers=owner)
    assert client.get(f"{API}/homefood").json()[0]["left"] == 5
    assert order(client, maria, kitchen, n=5).status_code == 201
    assert [d["name"] for d in client.get(f"{API}/homefood").json()] == ["Kesari"]


def test_selling_food_needs_a_number_and_ingredients(client, people, kitchen):  # noqa: F811
    owner = people[0]
    put = lambda **new: client.put(f"{API}/salons/{kitchen['id']}", json={**KITCHEN, **new}, headers=owner)  # noqa: E731
    assert put(fssai="").json()["detail"]["code"] == "fssai_needed"
    assert put(fssai="123").status_code == 422
    assert put(services=[{**KITCHEN["services"][0], "details": ""}]).json()["detail"]["code"] == "food_details"
    assert put().json()["status"] == "approved"
    assert put(fssai="99999999999999").json()["status"] == "pending"
    assert client.get(f"{API}/homefood").json() == []


def test_both_sides_hear_about_a_booking(client, people, shop):  # noqa: F811
    owner, maria, admin = people
    client.post(f"{API}/alerts/read", headers=owner)
    made = book(client, maria, shop).json()
    seen = codes(client, owner)
    assert seen["unread"] == 1 and seen["items"][0]["title"] == "New booking" and "24 Dec, 10:30 am" in seen["items"][0]["body"]
    assert PERSON["phone"] not in json.dumps(seen) and seen["items"][0]["go"] == "desk"
    client.patch(f"{API}/salon-bookings/{made['id']}", json={"status": "confirmed"}, headers=owner)
    assert codes(client, maria, "ta")["items"][0]["title"] == "உறுதியானது"
    client.patch(f"{API}/salon-bookings/{made['id']}", json={"status": "cancelled"}, headers=maria)
    assert codes(client, owner)["items"][0]["title"] == "Customer cancelled"
    assert any(i["go"] == "review" for i in codes(client, admin)["items"])
    assert client.get(f"{API}/alerts").status_code == 401


def test_push_reaches_the_browser_and_forgets_dead_ones(client, people, shop, db, monkeypatch):  # noqa: F811
    owner, maria, _ = people
    b64 = lambda raw: base64.urlsafe_b64encode(raw).rstrip(b"=").decode()  # noqa: E731
    point = ec.generate_private_key(ec.SECP256R1()).public_key().public_bytes(Encoding.X962, PublicFormat.UncompressedPoint)
    browser = {"endpoint": "https://fcm.googleapis.com/fcm/send/abc", "p256dh": b64(point), "auth": b64(b"0123456789abcdef")}
    assert client.post(f"{API}/push/test", headers=owner).status_code == 409
    for bad in ("http://fcm.googleapis.com/x", "https://localhost/x", "https://fcm.googleapis.com.evil.com/x", "https://a@fcm.googleapis.com/x"):
        assert client.post(f"{API}/push/subscriptions", json={**browser, "endpoint": bad}, headers=owner).status_code == 422
    assert client.post(f"{API}/push/subscriptions", json=browser, headers=owner).status_code == 204
    key = client.get(f"{API}/push/key").json()["key"]
    assert len(key) == 87 and key == client.get(f"{API}/push/key").json()["key"]

    sent, answer = [], SimpleNamespace(status_code=201, reason="", text="", headers={})
    monkeypatch.setattr(pywebpush.requests, "post", lambda url, **k: sent.append((url, k)) or answer)
    monkeypatch.setattr(alerts, "_pool", SimpleNamespace(submit=lambda f, *a: f(*a)))
    book(client, maria, shop)
    assert sent[0][0] == browser["endpoint"] and b"Haircut" not in sent[0][1]["data"]
    assert key in sent[0][1]["headers"]["Authorization"]
    answer.status_code = 410
    assert client.post(f"{API}/push/test", headers=owner).status_code == 204
    db.expire_all()
    assert db.query(PushSubscriptionRecord).count() == 0
