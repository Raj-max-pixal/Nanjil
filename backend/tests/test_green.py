from app import account
from app.models import PlantedTreeRecord, PlasticPledgeRecord, UserRecord
from sqlalchemy import select
from tests.test_city_people import client, login  # noqa: F401
from tests.test_problems import crowd  # noqa: F401
from tests.test_salons import API, db, people  # noqa: F401

NEEM = {"species": "neem", "count": 5, "town": "Nagercoil", "place": "Government school ground"}


def test_trees_and_the_pledge_count_without_naming_anyone(client, people, crowd, db):  # noqa: F811
    a, b, _ = crowd
    assert client.post(f"{API}/green/trees", json=NEEM).status_code == 401
    made = client.post(f"{API}/green/trees", json=NEEM, headers=a).json()
    assert made["trees"] == 5 and made["my_trees"] == 5 and made["recent"][0]["mine"]
    seen = client.get(f"{API}/green").json()
    assert seen["trees"] == 5 and "Person" not in str(seen)
    tree = made["recent"][0]["id"]
    assert client.delete(f"{API}/green/trees/{tree}", headers=b).status_code == 404
    assert client.put(f"{API}/green/pledge", headers=b).json()["pledges"] == 1
    assert client.put(f"{API}/green/pledge", headers=b).json()["pledges"] == 1
    with db as session:
        account.erase(session, session.scalar(select(PlantedTreeRecord.user_id)))
        account.erase(session, session.scalar(select(PlasticPledgeRecord.user_id)))
    after = client.get(f"{API}/green").json()
    assert after["trees"] == 0 and after["pledges"] == 0
