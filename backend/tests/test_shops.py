from sqlalchemy import select
from app.models import SalonRecord, SalonServiceRecord, UserRecord
from datetime import timedelta

import pytest

from app import salons
from app.models import SalonRecord
from app.shops_catalog import SHOPS
from tests.test_city_people import client, login  # noqa: F401
from tests.test_salons import API, EDIT, NOW, PERSON, clock, db, people, shop  # noqa: F401

STORE = {"address": "PWD Road, Nagercoil", "phone": "9445519644", "taking_bookings": True,
         "hours": [["08:00", "21:00"]] * 7,
         "services": [{"name": "Rice 5 kg", "price": 320}, {"name": "Milk 500 ml", "price": 28}]}


@pytest.fixture()
def store(client, people, db):  # noqa: F811
    db.get(SalonRecord, "shop-derik-mart").owner_id = db.get(SalonRecord, "shop-rajas-mall").owner_id = owner_id(client, people[0])
    db.commit()
    r = client.put(f"{API}/salons/shop-derik-mart", json=STORE, headers=people[0])
    assert r.status_code == 200, r.text
    return r.json()


def owner_id(client, headers):  # noqa: F811
    return client.get(f"{API}/users/me", headers=headers).json()["id"]


def order(client, headers, store, items=((0, 2), (1, 3)), time="18:15", day="2026-12-23", **extra):  # noqa: F811
    return client.post(f"{API}/salons/{store['id']}/orders", headers=headers, json={
        "items": [{"id": store["services"][i]["id"], "quantity": n} for i, n in items], "day": day, "time": time, **PERSON, **extra})


def test_shops_and_salons_are_listed_apart(client, db):  # noqa: F811
    shops, hair = client.get(f"{API}/shops").json(), client.get(f"{API}/salons").json()
    assert len(shops) == len(SHOPS) == len({s["id"] for s in SHOPS}) and len(hair) == 16
    assert {s["kind"] for s in hair} == {"salon"}
    assert {s["kind"] for s in shops} <= set(salons.SHOP_KINDS)
    assert all(s["rating"] == 0 and not s["bookable"] and len(s["id"]) <= 48 for s in shops)
    assert all(s["phone"] == "" or salons.clean_phone(s["phone"]) == s["phone"] for s in shops)


def test_order_uses_the_shops_prices(client, people, store):  # noqa: F811
    _, maria, _ = people
    r = order(client, maria, store, items=((0, 1), (1, 3), (0, 1)), price=1)
    assert r.status_code == 201, r.text
    made = r.json()
    assert made["price"] == 2 * 320 + 3 * 28 and made["status"] == "requested" and made["kind"] == "grocery"
    assert made["items"] == [{"name": "Rice 5 kg", "price": 320, "quantity": 2}, {"name": "Milk 500 ml", "price": 28, "quantity": 3}]
    assert made["service_name"] == "Rice 5 kg ×2, Milk 500 ml ×3"


def test_order_needs_an_open_shop_time_and_known_items(client, people, store):  # noqa: F811
    _, maria, _ = people
    code = lambda r: (r.status_code, r.json()["detail"]["code"])  # noqa: E731
    assert code(order(client, maria, store, time="22:00")) == (409, "shop_closed")
    assert code(order(client, maria, store, time="10:00")) == (409, "bad_time")  # ten minutes away
    assert code(order(client, maria, store, day="2027-01-15")) == (409, "bad_time")
    assert order(client, maria, store, items=((0, 51),)).status_code == 422
    assert order(client, maria, store, items=()).status_code == 422
    old = client.get(f"{API}/salons/{store['id']}").json()
    client.put(f"{API}/salons/{store['id']}", json=STORE, headers=people[0])
    assert code(order(client, maria, old)) == (409, "items_changed")
    assert client.post(f"{API}/salons/{store['id']}/bookings", headers=maria, json={
        "service_id": "x", "day": "2026-12-24", "time": "10:00", **PERSON}).json()["detail"]["code"] == "not_bookable"


def test_malls_and_salons_take_no_orders(client, people, store, shop):  # noqa: F811
    owner, maria, _ = people
    mall = client.put(f"{API}/salons/shop-rajas-mall", json=STORE, headers=owner).json()
    assert mall["bookable"] is False
    assert order(client, maria, mall).status_code == 409
    assert order(client, maria, shop).status_code == 409


def test_copies_go_by_the_hundred_but_groceries_do_not(client, db, people, store):  # noqa: F811
    maria = people[1]
    assert order(client, maria, store, items=((0, 51),)).status_code == 422
    db.get(SalonRecord, store["id"]).kind = "print"
    db.commit()
    assert order(client, maria, store, items=((0, 400),)).status_code == 201
    assert order(client, maria, store, items=((0, 1001),)).status_code == 422
    db.get(SalonRecord, store["id"]).kind = "medical"
    db.commit()
    assert order(client, maria, store).status_code == 409
    assert store["id"] in [s["id"] for s in client.get(f"{API}/shops").json()]


def test_order_journey(client, people, store, monkeypatch):  # noqa: F811
    owner, maria, _ = people
    made = order(client, maria, store).json()
    change = lambda who, status, **more: client.patch(f"{API}/salon-bookings/{made['id']}", json={"status": status, **more}, headers=who)  # noqa: E731
    assert change(maria, "ready").status_code == 409
    assert change(owner, "ready").json()["status"] == "ready"
    assert change(maria, "cancelled").status_code == 409  # already packed
    assert client.get(f"{API}/salon-bookings", headers=maria).json()[0]["past"] is False
    monkeypatch.setattr(salons, "now_ist", lambda: NOW + timedelta(days=1))
    done = change(owner, "completed").json()
    assert done["status"] == "completed" and done["past"] is True


def test_salon_appointments_have_no_ready_step(client, people, shop):  # noqa: F811
    from tests.test_salons import book
    made = book(client, people[1], shop).json()
    assert client.patch(f"{API}/salon-bookings/{made['id']}", json={"status": "ready"}, headers=people[0]).status_code == 409


def test_new_shop_and_salon_rules(client, people):  # noqa: F811
    owner = people[0]
    place = {"name": "Kumari Stores", "area": "Thuckalay", "latitude": 8.25, "longitude": 77.31}
    made = client.post(f"{API}/salons", json={**STORE, **place, "kind": "grocery"}, headers=owner)
    assert made.status_code == 201 and made.json()["kind"] == "grocery"
    assert client.post(f"{API}/salons", json={**STORE, **place, "kind": "casino"}, headers=owner).status_code == 422
    assert client.post(f"{API}/salons", json={**STORE, **place}, headers=owner).status_code == 422  # a salon needs lengths
    assert client.post(f"{API}/salons", json={**EDIT, **place}, headers=owner).status_code == 201


def test_prices_are_compared_across_shops_that_listed_them(client, people, db):  # noqa: F811
    for n, (slug, price) in enumerate([("a", 60), ("b", 45)]):
        owner = db.scalar(select(UserRecord).where(UserRecord.username == "owner1"))
        db.add(SalonRecord(id=f"g-{slug}", kind="grocery", name=f"Store {slug}", area="Nagercoil", owner_id=owner.id, status="approved"))
        db.add(SalonServiceRecord(id=f"i-{slug}", salon_id=f"g-{slug}", name="Tomato 1 kg", price=price, position=n))
    db.commit()
    rows = client.get(f"{API}/prices?q=tomato&group=grocery").json()
    assert [r["price"] for r in rows] == [45, 60] and rows[0]["shop"] == "Store b"
    assert client.get(f"{API}/prices?q=tomato&group=food").json() == []
    assert client.get(f"{API}/prices?q=%25%25&group=grocery").status_code == 200
    assert len([s for s in client.get(f"{API}/shops").json() if s["kind"] == "theatre"]) == 6
    assert len([s for s in client.get(f"{API}/shops").json() if s["kind"] == "games"]) == 6
    kinds = [s["kind"] for s in client.get(f"{API}/shops").json()]
    assert kinds.count("hospital") == 10 and kinds.count("park") == 6
