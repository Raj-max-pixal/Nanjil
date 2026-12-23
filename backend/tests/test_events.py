from datetime import date, datetime

import pytest

from app import salons
from app.events import seed_events
from app.events_catalog import EVENTS
from tests.test_city_people import client, login  # noqa: F401
from tests.test_salons import API, clock, db, people  # noqa: F401
from tests.test_spot_photos import picture

SHOW = {"title": "Nagercoil open chess day", "kind": "sports", "place": "Town hall", "town": "Nagercoil", "day": "2027-01-09",
        "end_day": "2027-01-09", "time": "09:30", "summary": "Open to all ages. Bring your own board.", "price": "Free"}


@pytest.fixture()
def calendar(db):  # noqa: F811
    seed_events(db)
    seed_events(db)


def test_built_in_dates_are_well_formed(client, calendar):  # noqa: F811
    assert len({e["id"] for e in EVENTS}) == len(EVENTS) == 35
    for e in EVENTS:
        assert len(e["id"]) <= 48 and len(e["title"]) <= 140 and e["title_ta"] and e["link"].startswith("https://")
        assert e["day"] <= e["end_day"] and bool(e["summary"]) == bool(e["summary_ta"])
        assert e["basis"] in ("official", "news", "calendar", "expected")
    days = {e["id"]: e["day"] for e in EVENTS}
    assert days["pongal-2027"].strftime("%a") == days["thai-poosam-2027"].strftime("%a") == days["good-friday-2027"].strftime("%a") == "Fri"
    assert date(2027, 3, 9).strftime("%a") == "Tue" and days["deepavali-2027"].strftime("%a") == "Thu"


def test_only_current_and_coming_events_show(client, calendar, monkeypatch):  # noqa: F811
    first = client.get(f"{API}/city-events").json()
    assert first[0]["id"] == "suchindram-margazhi-2026" and first[1]["id"] == "suchindram-car-2026" and first[1]["holiday"] == "local"
    monkeypatch.setattr(salons, "now_ist", lambda: datetime(2026, 12, 25, 0, 5))
    assert client.get(f"{API}/city-events").json()[0]["id"] == "christmas-2026"


def test_an_added_event_is_public_only_after_a_check(client, people, calendar):  # noqa: F811
    owner, maria, admin = people
    made = client.post(f"{API}/city-events", json=SHOW, headers=owner)
    assert made.status_code == 201, made.text
    eid = made.json()["id"]
    assert client.get(f"{API}/city-events/{eid}", headers=maria).status_code == 404
    assert client.post(f"{API}/city-events/{eid}/going", headers=maria).status_code == 404
    sent = client.post(f"{API}/spot-photos", headers=owner, files={"photo": ("a.jpg", picture(), "image/jpeg")},
                       data={"spot_id": f"event:{eid}", "caption": "", "own_photo": "true"})
    assert sent.status_code == 201, sent.text
    assert client.post(f"{API}/admin/city-events/{eid}/decision", json={"approve": True}, headers=owner).status_code == 403
    assert client.post(f"{API}/admin/city-events/{eid}/decision", json={"approve": False}, headers=admin).status_code == 422
    assert client.post(f"{API}/admin/city-events/{eid}/decision", json={"approve": True}, headers=admin).status_code == 204
    assert client.get(f"{API}/alerts", headers=owner).json()["items"][0]["go"] == f"event-{eid}"
    assert client.post(f"{API}/city-events/{eid}/going", headers=maria).json()["going"] == 1
    assert client.post(f"{API}/city-events/{eid}/cancel", headers=maria).status_code == 403
    assert client.post(f"{API}/city-events/{eid}/cancel", headers=owner).json()["cancelled"] is True
    assert client.get(f"{API}/alerts", headers=maria).json()["items"][0]["title"] == "Event cancelled"
    assert client.delete(f"{API}/city-events/{eid}", headers=owner).status_code == 204
    assert client.get(f"{API}/spot-photos/mine", headers=owner).json() == []


def test_dates_links_and_built_in_events_are_protected(client, people, calendar):  # noqa: F811
    owner, _, admin = people
    for bad in ({"day": "2026-12-22"}, {"end_day": "2027-01-08"}, {"day": "2028-06-01", "end_day": "2028-06-01"}, {"time": "25:00"},
                {"link": "javascript:alert(1)"}, {"kind": "public"}, {"phone": "12"}):
        assert client.post(f"{API}/city-events", json={**SHOW, **bad}, headers=owner).status_code == 422, bad
    assert client.delete(f"{API}/city-events/pongal-2027", headers=owner).status_code == 403
    assert client.post(f"{API}/admin/city-events/pongal-2027/decision", json={"approve": False, "review_note": "x"}, headers=admin).status_code == 409
    assert client.post(f"{API}/city-events/pongal-2027/going", headers=owner).json()["i_go"] is True
    assert client.delete(f"{API}/city-events/pongal-2027/going", headers=owner).json()["going"] == 0


def test_anyone_can_share_a_past_festival_photo_after_a_check(client, people, calendar):  # noqa: F811
    _, maria, admin = people
    send = lambda spot: client.post(f"{API}/spot-photos", headers=maria, files={"photo": ("a.jpg", picture(), "image/jpeg")},  # noqa: E731
                                    data={"spot_id": spot, "caption": "2024, the car on East Street", "own_photo": "true"})
    assert send("fest:nothing").status_code == 422
    sent = send("fest:suchindram-margazhi")
    assert sent.status_code == 201, sent.text
    where = f"{API}/spot-photos?spot_id=fest:suchindram-margazhi"
    assert client.get(where).json() == []
    client.post(f"{API}/admin/spot-photos/{sent.json()['id']}/decision", json={"approve": True}, headers=admin)
    assert client.get(where).json()[0]["caption"].startswith("2024")
    assert client.get(f"{API}/spot-photos").json() == []
