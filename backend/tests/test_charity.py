from datetime import UTC, datetime, timedelta

from sqlalchemy import select

from app import account
from app.models import CharityRecord, FoodGiftRecord
from tests.test_city_people import client, login  # noqa: F401
from tests.test_problems import crowd  # noqa: F401
from tests.test_salons import API, db, people  # noqa: F401

HOME = {"name": "Anbu Test Home", "kind": "elders", "town": "Nagercoil", "about": "We feed forty elders every day.", "phone": "98765 00011"}


def food(**extra):
    now = datetime.now(UTC)
    return {"occasion": "housewarming", "food": "Rice, sambar and payasam", "people": 40, "veg": True,
            "cooked_at": now.isoformat(), "pickup_by": (now + timedelta(hours=3)).isoformat(), "town": "Nagercoil",
            "address": "12 Test Street, near the park", "phone": "98765 00022", "safe": True, **extra}


def test_leftover_food_reaches_one_checked_charity(client, people, crowd):  # noqa: F811
    donor, home, other = crowd
    moderator = people[2]
    assert client.put(f"{API}/charity/mine", json=HOME, headers=home).json()["status"] == "pending"
    assert client.get(f"{API}/charity").json()["charities"] == []
    cid = client.get(f"{API}/admin/charities", headers=moderator).json()[0]["id"]
    assert client.post(f"{API}/admin/charities/{cid}/approve", headers=other).status_code == 403
    assert client.post(f"{API}/admin/charities/{cid}/approve", headers=moderator).status_code == 204

    old = datetime.now(UTC) - timedelta(hours=8)
    assert client.post(f"{API}/charity/food", json=food(cooked_at=old.isoformat()), headers=donor).status_code == 422
    assert client.post(f"{API}/charity/food", json=food(safe=False), headers=donor).status_code == 422
    made = client.post(f"{API}/charity/food", json=food(), headers=donor)
    assert made.status_code == 201, made.text
    gid = made.json()["id"]

    # Nobody else sees the post, the address or the number.
    for who in ({}, other):
        seen = client.get(f"{API}/charity", headers=who)
        assert seen.json()["waiting"] == [] and "Test Street" not in seen.text and "9876500022" not in seen.text
    waiting = client.get(f"{API}/charity", headers=home).json()["waiting"][0]
    assert waiting["address"] == "" and waiting["phone"] == ""
    assert client.post(f"{API}/charity/food/{gid}/take", headers=other).status_code == 403

    taken = client.post(f"{API}/charity/food/{gid}/take", headers=home).json()
    assert taken["address"].startswith("12 Test") and taken["phone"] == "9876500022"
    assert client.get(f"{API}/charity", headers=donor).json()["mine"][0]["other_name"] == HOME["name"]
    assert client.post(f"{API}/charity/food/{gid}/cancel", headers=home).status_code == 403
    done = client.post(f"{API}/charity/food/{gid}/collected", headers=home).json()
    assert done["status"] == "collected" and done["address"] == ""


def test_deleting_accounts_removes_charity_and_food(client, people, crowd, db):  # noqa: F811
    donor, home, _ = crowd
    client.put(f"{API}/charity/mine", json=HOME, headers=home)
    cid = client.get(f"{API}/admin/charities", headers=people[2]).json()[0]["id"]
    client.post(f"{API}/admin/charities/{cid}/approve", headers=people[2])
    gid = client.post(f"{API}/charity/food", json=food(), headers=donor).json()["id"]
    client.post(f"{API}/charity/food/{gid}/take", headers=home)
    with db as session:
        account.erase(session, session.scalar(select(CharityRecord.owner_id)))
        assert session.scalars(select(CharityRecord)).all() == []
        gift = session.scalar(select(FoodGiftRecord))
        session.refresh(gift)
        assert gift.status == "open" and gift.charity_id is None
        account.erase(session, gift.donor_id)
        assert session.scalars(select(FoodGiftRecord)).all() == []
