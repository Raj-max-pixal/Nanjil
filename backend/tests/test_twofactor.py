import time

from app.db import session_factory
from app.models import AuditLogRecord, TwoFactorRecord
from app.twofactor import STEP, totp
from tests.test_city_people import client, login  # noqa: F401
from tests.test_salons import API, db, people  # noqa: F401


def test_totp_matches_the_standard():
    # RFC 6238 test secret "12345678901234567890" at time 59.
    assert totp("GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ", 1) == "287082"


def test_admin_needs_the_code_once_it_is_on(client, people):  # noqa: F811
    owner, _, admin = people
    assert client.post(f"{API}/auth/2fa/setup", json={"password": "x"}, headers=owner).status_code == 403
    assert client.post(f"{API}/auth/2fa/setup", json={"password": "wrong"}, headers=admin).status_code == 403
    secret = client.post(f"{API}/auth/2fa/setup", json={"password": "Admin@123"}, headers=admin).json()["secret"]
    sign_in = {"username": "admin", "password": "Admin@123"}
    assert client.post(f"{API}/auth/login", json=sign_in).status_code == 200
    now = int(time.time()) // STEP
    codes = client.post(f"{API}/auth/2fa/enable", json={"code": totp(secret, now - 1)}, headers=admin).json()["recovery_codes"]
    refused = client.post(f"{API}/auth/login", json=sign_in)
    assert refused.status_code == 401 and refused.json()["detail"]["code"] == "two_factor_needed"
    assert client.post(f"{API}/auth/login", json={**sign_in, "code": totp(secret, now - 1)}).status_code == 401
    assert client.post(f"{API}/auth/login", json={**sign_in, "code": totp(secret, now)}).status_code == 200
    assert client.post(f"{API}/auth/login", json={**sign_in, "code": codes[0]}).status_code == 200
    assert client.post(f"{API}/auth/login", json={**sign_in, "code": codes[0]}).status_code == 401
    assert client.post(f"{API}/auth/2fa/disable", json={"code": codes[1]}, headers=admin).status_code == 200
    assert client.post(f"{API}/auth/login", json=sign_in).status_code == 200


def test_recovery_codes_are_kept_hashed_and_never_logged(client, people, db, caplog):  # noqa: F811
    _, _, admin = people
    caplog.set_level("DEBUG")
    secret = client.post(f"{API}/auth/2fa/setup", json={"password": "Admin@123"}, headers=admin).json()["secret"]
    done = client.post(f"{API}/auth/2fa/enable", json={"code": totp(secret, int(time.time()) // STEP)}, headers=admin)
    codes = done.json()["recovery_codes"]
    assert done.headers["cache-control"] == "no-store"
    client.post(f"{API}/auth/login", json={"username": "admin", "password": "Admin@123", "code": codes[0]})
    with session_factory() as session:
        stored = str([r.recovery for r in session.query(TwoFactorRecord)])
        stored += str([[getattr(a, c.name) for c in AuditLogRecord.__table__.columns] for a in session.query(AuditLogRecord)])
    for code in codes:
        assert len(code) == 17
        for part in (code, code.replace("-", "")):
            assert part not in stored and part not in caplog.text
