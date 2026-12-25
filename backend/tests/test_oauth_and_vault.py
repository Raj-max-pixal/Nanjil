import base64
import os
from urllib.parse import parse_qs, urlsplit

import pytest

from app import oauth, vault
from tests.test_city_people import client, login  # noqa: F401

AUTH = "/api/v1/auth"
VERIFIER = "v" * 48
CHALLENGE = oauth._challenge(VERIFIER)


@pytest.fixture()
def google(monkeypatch):
    monkeypatch.setenv("GOOGLE_CLIENT_ID", "id")
    monkeypatch.setenv("GOOGLE_CLIENT_SECRET", "secret")
    monkeypatch.setenv("PUBLIC_API_URL", "http://testserver")
    accounts = {"alice": ("111", "Alice Raj"), "bob": ("222", "ஆனந்த்")}
    monkeypatch.setattr(oauth, "read_account", lambda provider, code, verifier: accounts[code])


def begin(client, web=oauth.WEB_ORIGINS[0]):  # noqa: F811
    r = client.get(f"{AUTH}/oauth/google/start", params={"challenge": CHALLENGE, "web": web}, follow_redirects=False)
    return r, parse_qs(urlsplit(r.headers["location"]).query)


def finish(client, code, state):  # noqa: F811
    r = client.get(f"{AUTH}/oauth/google/callback", params={"code": code, "state": state}, follow_redirects=False)
    return r.headers["location"], parse_qs(urlsplit(r.headers["location"]).query)


def sign_in(client, code="alice"):  # noqa: F811
    _, query = begin(client)
    ticket = finish(client, code, query["state"][0])[1]["login_code"][0]
    return ticket, client.post(f"{AUTH}/oauth/exchange", json={"code": ticket, "verifier": VERIFIER})


def test_only_configured_providers_are_offered(client, google):  # noqa: F811
    assert client.get(f"{AUTH}/providers").json() == ["google"]
    r = client.get(f"{AUTH}/oauth/github/start", params={"challenge": CHALLENGE}, follow_redirects=False)
    assert "login_error=unavailable" in r.headers["location"]


def test_social_sign_in_creates_one_account_and_reuses_it(client, google):  # noqa: F811
    r, query = begin(client)
    assert r.headers["location"].startswith("https://accounts.google.com/")
    assert query["code_challenge_method"] == ["S256"] and "secret" not in r.headers["location"]
    assert "httponly" in r.headers["set-cookie"].lower()
    ticket, first = sign_in(client)
    user = first.json()["user"]
    assert first.status_code == 200 and user["full_name"] == "Alice Raj" and user["roles"] == ["citizen"]
    assert client.get("/api/v1/users/me", headers={"Authorization": f"Bearer {first.json()['access_token']}"}).status_code == 200
    # A code works once.
    assert client.post(f"{AUTH}/oauth/exchange", json={"code": ticket, "verifier": VERIFIER}).status_code == 401
    assert sign_in(client)[1].json()["user"]["id"] == user["id"]
    assert sign_in(client, "bob")[1].json()["user"]["id"] != user["id"]


def test_stolen_or_forged_links_do_not_work(client, google):  # noqa: F811
    _, query = begin(client)
    ticket = finish(client, "alice", query["state"][0])[1]["login_code"][0]
    assert client.post(f"{AUTH}/oauth/exchange", json={"code": ticket, "verifier": "x" * 48}).status_code == 401
    begin(client)
    assert finish(client, "alice", "wrong-state")[1]["login_error"] == ["expired"]
    client.cookies.clear()
    assert finish(client, "alice", query["state"][0])[1]["login_error"] == ["expired"]


def test_sign_in_only_returns_to_our_own_site(client, google):  # noqa: F811
    _, query = begin(client, web="https://evil.example")
    location, _ = finish(client, "alice", query["state"][0])
    assert location.startswith(oauth.WEB_ORIGINS[0] + "/?")


def test_sign_in_returns_to_the_android_app(client, google):  # noqa: F811
    _, query = begin(client, web=oauth.APP_LINK)
    location, answer = finish(client, "alice", query["state"][0])
    assert location.startswith("naanjil://signin/?")
    done = client.post(f"{AUTH}/oauth/exchange", json={"code": answer["login_code"][0], "verifier": VERIFIER})
    assert done.status_code == 200


KEY = {"salt": base64.b64encode(os.urandom(16)).decode(), "iterations": 600_000,
       "wrapped_key": base64.b64encode(os.urandom(60)).decode()}


def put(client, headers, n=1, size=100):  # noqa: F811
    return client.post("/api/v1/vault/documents", headers=headers, data={"id": f"{n:032x}", "meta": base64.b64encode(b"m" * 60).decode()},
                       files={"data": ("d", b"\x01" * size, "application/octet-stream")})


def test_locker_is_private_and_can_be_emptied(client, monkeypatch):  # noqa: F811
    maria, admin = login(client, "maria", "Citizen@123"), login(client, "admin", "Admin@123")
    assert client.get("/api/v1/vault").status_code == 401
    assert put(client, maria).json()["detail"]["code"] == "vault_missing"
    assert client.post("/api/v1/vault", json=KEY | {"iterations": 1000}, headers=maria).status_code == 422
    assert client.post("/api/v1/vault", json=KEY, headers=maria).status_code == 201
    assert client.post("/api/v1/vault", json=KEY, headers=maria).status_code == 409
    assert put(client, maria).status_code == 201
    path = f"/api/v1/vault/documents/{1:032x}"
    read = client.get(path, headers=maria)
    assert read.content == b"\x01" * 100 and read.headers["cache-control"] == "no-store"
    # Not even an administrator can reach someone else's documents.
    assert client.get(path, headers=admin).status_code == 404
    assert client.delete(path, headers=admin).status_code == 404
    assert client.get("/api/v1/vault", headers=admin).json() == {"key": None, "documents": []}
    monkeypatch.setattr(vault, "MAX_DOCUMENTS", 1)
    assert put(client, maria, 2).json()["detail"]["code"] == "vault_full"
    monkeypatch.setattr(vault, "MAX_DOCUMENT_BYTES", 50)
    assert put(client, maria, 3).status_code == 413
    assert client.delete("/api/v1/vault", headers=maria).status_code == 204
    assert client.get("/api/v1/vault", headers=maria).json() == {"key": None, "documents": []}
