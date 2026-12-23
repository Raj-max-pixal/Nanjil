import re

import pytest

from app import account
from app.education_catalog import EDUCATION
from app.models import SalonRecord
from app.salons import EDUCATION_KINDS, FACTS, SOCIAL, STREAMS, clean_link
from tests.test_city_people import client, login  # noqa: F401
from tests.test_salons import API, EDIT, db, people, shop  # noqa: F401
from tests.test_shops import owner_id

EDU = {"address": "Church Road, Nagercoil", "phone": "9876500011", "hours": [["09:00", "16:00"]] * 5 + [None, None],
       "services": [{"name": "Class 1 to 5, one year", "price": 25000}]}


def test_the_list_is_well_formed():
    assert len({e["id"] for e in EDUCATION}) == len(EDUCATION)
    for e in EDUCATION:
        assert e["kind"] in EDUCATION_KINDS and e["facts"]["stream"] in STREAMS[e["kind"]], e["id"]
        assert set(e["facts"]["items"]) <= set(FACTS) and e["facts"]["items"]["status"] and e["facts"]["sources"], e["id"]
        assert all(len(v) <= 600 for v in e["facts"]["items"].values()), e["id"]
        for name, link in e["links"].items():
            assert clean_link(link, SOCIAL[name]) == link, link


def test_the_district_list_keeps_personal_numbers_out():
    listed = [e for e in EDUCATION if e["id"].startswith("edu-kk-")]
    assert len(listed) > 480 and len({e["name"] for e in listed}) == len(listed)
    assert all(len(e["name"]) <= 120 and (not e["phone"] or re.fullmatch(r"0465[12]\d{6}", e["phone"])) for e in listed)


def test_schools_have_their_own_list(client, db):  # noqa: F811
    rows = client.get(f"{API}/shops?kind=education").json()
    assert len(rows) == len(EDUCATION) and all(r["kind"] in EDUCATION_KINDS and r["facts"]["items"] for r in rows)
    assert not {r["id"] for r in client.get(f"{API}/shops").json()} & {r["id"] for r in rows}
    assert {r["kind"] for r in client.get(f"{API}/shops?kind=college").json()} == {"college"}
    one = client.get(f"{API}/salons/edu-holycross").json()
    assert one["links"]["instagram"].startswith("https://www.instagram.com/") and one["bookable"] is False


@pytest.mark.parametrize("name,link", [
    ("instagram", "https://evil.example/instagram.com"), ("instagram", "https://instagram.com.evil.example/a"), ("facebook", "javascript:alert(1)"),
    ("youtube", "https://youtube.com@evil.example/x"), ("facebook", "https://facebook.com"), ("tiktok", "https://tiktok.com/@a")])
def test_social_links_go_where_they_say(client, people, shop, name, link):  # noqa: F811
    assert client.put(f"{API}/salons/{shop['id']}", json={**EDIT, "links": {name: link}}, headers=people[0]).status_code == 422


def test_an_owner_adds_social_links(client, people, shop):  # noqa: F811
    put = lambda **x: client.put(f"{API}/salons/{shop['id']}", json={**EDIT, **x}, headers=people[0])  # noqa: E731
    saved = put(links={"instagram": "instagram.com/jees_salon", "facebook": ""}, website="jees.example.in").json()
    assert saved["links"] == {"instagram": "https://instagram.com/jees_salon"} and saved["website"] == "https://jees.example.in"
    assert put().json()["links"] == saved["links"]
    assert put(links={}).json()["links"] == {}


def test_a_school_writes_its_own_facts(client, db, people):  # noqa: F811
    owner, maria, _ = people
    db.get(SalonRecord, "edu-avk").owner_id = owner_id(client, owner)
    db.commit()
    was = client.get(f"{API}/salons/edu-avk").json()["facts"]
    put = lambda **x: client.put(f"{API}/salons/edu-avk", json={**EDU, **x}, headers=owner)  # noqa: E731
    assert put(facts=was["items"]).json()["facts"]["sources"] == was["sources"]
    new = put(facts={"status": "CBSE school", "after": "Our students join many colleges."}).json()["facts"]
    assert new["sources"] == [] and new["stream"] == "cbse" and new["items"]["after"]
    assert put(facts={"rank": "Number one"}).status_code == 422 and put(facts={"status": "x" * 601}).status_code == 422
    assert put(stream="engineering", facts={"status": "A"}).status_code == 422
    r = client.post(f"{API}/salons/edu-avk/reviews", json={"rating": 4, "role": "alumni", "body": "I am an engineer now."}, headers=maria)
    assert r.json()["reviews"][0]["role"] == "alumni"
    account.erase(db, owner_id(client, owner))
    assert client.get(f"{API}/salons/edu-avk").json()["facts"] == was


def test_a_new_school_needs_its_board(client, people):  # noqa: F811
    new = {**EDU, "kind": "school", "name": "Little Flower School", "area": "Nagercoil", "latitude": 8.18, "longitude": 77.41}
    assert client.post(f"{API}/salons", json={**new, "facts": {}}, headers=people[1]).status_code == 422
    made = client.post(f"{API}/salons", json={**new, "facts": {"fees": "25,000 a year"}, "stream": "state"}, headers=people[1])
    assert made.status_code == 201 and made.json()["facts"]["stream"] == "state"
