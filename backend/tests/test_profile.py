from tests.test_city_people import client, login  # noqa: F401

ME = "/api/v1/users/me"


def test_profile_shows_real_counts_and_own_posts(client):  # noqa: F811
    maria = login(client, "maria", "Citizen@123")
    admin = login(client, "admin", "Admin@123")
    assert client.get(f"{ME}/profile").status_code == 401
    start = client.get(f"{ME}/profile", headers=maria).json()
    assert (start["posts"], start["followers"], start["following"], start["photos"]) == (0, 0, 0, 0)

    mine = client.post("/api/v1/posts", json={"body": "Sunrise today", "category": "Tourism"}, headers=maria).json()
    other = client.post("/api/v1/posts", json={"body": "Road notice", "category": "Community"}, headers=admin).json()
    client.post(f"/api/v1/users/{start['user']['id']}/follow", headers=admin)
    client.post(f"/api/v1/posts/{other['id']}/save", headers=maria)

    now = client.get(f"{ME}/profile", headers=maria).json()
    assert (now["posts"], now["followers"], now["following"]) == (1, 1, 0)
    assert [p["id"] for p in client.get(f"{ME}/posts", headers=maria).json()] == [mine["id"]]
    assert [p["id"] for p in client.get(f"{ME}/posts", params={"saved": True}, headers=maria).json()] == [other["id"]]


def test_name_and_town_can_be_changed_but_nothing_else(client):  # noqa: F811
    maria = login(client, "maria", "Citizen@123")
    sent = {"full_name": "  மரியா ", "locality": "Colachel", "roles": ["platform_admin"], "badge": "official"}
    changed = client.patch(ME, json=sent, headers=maria)
    assert changed.status_code == 200
    me = client.get(ME, headers=maria).json()
    assert me["full_name"] == "மரியா" and me["locality"] == "Colachel"
    assert me["roles"] == ["citizen"] and me["badge"] != "official"
    assert client.patch(ME, json={"full_name": " ", "locality": "X"}, headers=maria).status_code == 422
