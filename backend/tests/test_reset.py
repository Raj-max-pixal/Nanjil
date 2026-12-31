from tests.test_city_people import client, login  # noqa: F401
from tests.test_salons import API, db, people  # noqa: F401


def username(client, headers):
    return client.get(f"{API}/users/me", headers=headers).json()["username"]


def test_a_code_works_once(client, people):  # noqa: F811
    owner, maria, admin = people
    name = username(client, maria)
    assert client.post(f"{API}/admin/password-codes", json={"username": name}, headers=owner).status_code == 403
    code = client.post(f"{API}/admin/password-codes", json={"username": name}, headers=admin).json()["code"]
    body = {"username": name, "code": code.lower(), "new_password": "a-new-password-1"}
    assert client.post(f"{API}/auth/reset-password", json=body).status_code == 204
    assert client.post(f"{API}/auth/reset-password", json=body).status_code == 400
    assert client.post(f"{API}/auth/login", json={"username": name, "password": "a-new-password-1"}).status_code == 200


def test_guessing_kills_the_code_and_staff_are_refused(client, people):  # noqa: F811
    _, maria, admin = people
    name = username(client, maria)
    code = client.post(f"{API}/admin/password-codes", json={"username": name}, headers=admin).json()["code"]
    for _ in range(5):
        wrong = {"username": name, "code": "AAAA-AAAA", "new_password": "a-new-password-1"}
        assert client.post(f"{API}/auth/reset-password", json=wrong).status_code == 400
    right = {"username": name, "code": code, "new_password": "a-new-password-1"}
    assert client.post(f"{API}/auth/reset-password", json=right).status_code == 400
    assert client.post(f"{API}/admin/password-codes", json={"username": username(client, admin)}, headers=admin).status_code == 403
