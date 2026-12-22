import io
import json
from pathlib import Path

import pytest
from PIL import Image

from app import spot_photos
from app.spot_photos import SPOT_IDS
from tests.test_city_people import client, login  # noqa: F401

URL = "/api/v1/spot-photos"


def picture(size=(1200, 900), fmt="JPEG", gps=False):
    image = Image.new("RGB", size, "teal")
    out = io.BytesIO()
    if gps:
        exif = Image.Exif()
        exif[0x010F] = "SecretPhone"
        exif.get_ifd(0x8825)[1] = "N"
        exif.get_ifd(0x8825)[2] = (8.0, 10.0, 30.0)
        image.save(out, format=fmt, exif=exif)
    else:
        image.save(out, format=fmt)
    return out.getvalue()


def send(client, headers, data=None, **form):
    return client.post(URL, headers=headers, files={"photo": ("a.jpg", data or picture(), "image/jpeg")},
                       data={"spot_id": "kalikesam", "own_photo": "true", "caption": " Morning ", **form})


@pytest.fixture()
def maria(client):  # noqa: F811
    return login(client, "maria", "Citizen@123")


@pytest.fixture()
def admin(client):  # noqa: F811
    return login(client, "admin", "Admin@123")


def test_photo_is_private_until_approved_and_can_be_taken_down(client, maria, admin):  # noqa: F811
    sent = send(client, maria)
    assert sent.status_code == 201, sent.text
    photo = sent.json()
    assert photo["status"] == "pending" and photo["caption"] == "Morning" and "user_id" not in photo
    assert client.get(URL).json() == []
    assert client.get(f"{URL}/{photo['id']}/image").status_code == 404
    review = f"/api/v1/admin/spot-photos/{photo['id']}"
    assert client.get(f"{review}/image").status_code == 401
    assert client.get(f"{review}/image", headers=maria).status_code == 403
    assert client.get(f"{review}/image", headers=admin).status_code == 200
    assert [p["id"] for p in client.get("/api/v1/admin/spot-photos/pending", headers=admin).json()] == [photo["id"]]

    assert client.post(f"{review}/decision", json={"approve": True}, headers=maria).status_code == 403
    assert client.post(f"{review}/decision", json={"approve": True}, headers=admin).status_code == 200
    assert len(client.get(URL, params={"spot_id": "kalikesam"}).json()) == 1
    assert client.get(URL, params={"spot_id": "colachel"}).json() == []
    assert client.get(f"{URL}/{photo['id']}/image").headers["content-type"] == "image/jpeg"

    assert client.post(f"{review}/decision", json={"approve": False}, headers=admin).status_code == 409
    down = client.post(f"{review}/decision", json={"approve": False, "review_note": "Shows a face"}, headers=admin)
    assert down.json()["status"] == "rejected"
    assert client.get(URL).json() == []
    assert client.get(f"{URL}/{photo['id']}/image").status_code == 404
    assert client.get(f"{URL}/mine", headers=maria).json()[0]["review_note"] == "Shows a face"


def test_location_metadata_is_removed_and_image_is_resized(client, maria, admin):  # noqa: F811
    original = picture((4000, 3000), gps=True)
    assert b"SecretPhone" in original
    photo = send(client, maria, original).json()
    client.post(f"/api/v1/admin/spot-photos/{photo['id']}/decision", json={"approve": True}, headers=admin)
    for size, side in (("full", 2048), ("thumb", 560)):
        data = client.get(f"{URL}/{photo['id']}/image", params={"size": size}).content
        saved = Image.open(io.BytesIO(data))
        assert max(saved.size) == side and not saved.getexif() and b"SecretPhone" not in data


@pytest.mark.parametrize("data,form,code", [
    (b"<svg onload=alert(1)>", {}, "invalid_image"),
    (picture(fmt="GIF"), {}, "invalid_image"),
    (picture((200, 200)), {}, "image_too_small"),
    (None, {"spot_id": "nowhere"}, "invalid_spot"),
    (None, {"own_photo": "false"}, "permission_required"),
])
def test_bad_uploads_are_refused(client, maria, data, form, code):  # noqa: F811
    response = send(client, maria, data, **form)
    assert response.status_code == 422 and response.json()["detail"]["code"] == code


def test_sign_in_quota_and_storage_limits(client, maria, monkeypatch):  # noqa: F811
    assert send(client, {}).status_code == 401
    monkeypatch.setattr(spot_photos, "MAX_PENDING_PER_USER", 1)
    assert send(client, maria).status_code == 201
    assert send(client, maria).json()["detail"]["code"] == "too_many_pending"
    monkeypatch.setattr(spot_photos, "MAX_PENDING_PER_USER", 9)
    monkeypatch.setattr(spot_photos, "MAX_TOTAL_BYTES", 10)
    assert send(client, maria).json()["detail"]["code"] == "storage_full"


@pytest.mark.parametrize("kind", ["post", "report"])
def test_photo_on_a_post_or_report_shows_only_after_approval(client, maria, admin, kind):  # noqa: F811
    if kind == "post":
        made = client.post("/api/v1/posts", json={"body": "Sunrise today", "category": "Community"}, headers=maria).json()
        shown = lambda: next(p for p in client.get("/api/v1/feed").json() if p["id"] == made["id"])["image_url"]  # noqa: E731
    else:
        made = client.post("/api/v1/complaints", headers=maria, json={
            "title": "Deep pothole", "category": "Road damage", "description": "Near the school gate",
            "locality": "Thuckalay", "latitude": 8.24291234, "longitude": 77.3}).json()
        assert made["latitude"] == 8.2429 and made["locality"] == "Thuckalay" and "reporter_id" not in made
        assert [c["id"] for c in client.get("/api/v1/complaints/mine", headers=maria).json()] == [made["id"]]
        assert client.get("/api/v1/complaints/mine", headers=admin).json() == []
        shown = lambda: client.get(f"/api/v1/complaints/{made['id']}").json()["photo_url"]  # noqa: E731
    target = f"{kind}:{made['id']}"
    assert send(client, admin, spot_id=target).json()["detail"]["code"] == "invalid_spot"
    photo = send(client, maria, spot_id=target)
    assert photo.status_code == 201, photo.text
    assert send(client, maria, spot_id=target).json()["detail"]["code"] == "already_has_photo"
    assert shown() is None
    decide = f"/api/v1/admin/spot-photos/{photo.json()['id']}/decision"
    client.post(decide, json={"approve": True}, headers=admin)
    assert client.get(shown()).headers["content-type"] == "image/jpeg"
    assert client.get(URL).json() == []  # not mixed into the tourist photos
    client.post(decide, json={"approve": False, "review_note": "Shows a face"}, headers=admin)
    assert shown() is None


def test_only_the_owner_can_delete(client, maria, admin):  # noqa: F811
    photo = send(client, maria).json()
    assert client.delete(f"{URL}/{photo['id']}", headers=admin).status_code == 404
    assert client.delete(f"{URL}/{photo['id']}", headers=maria).status_code == 204
    assert client.get(f"{URL}/mine", headers=maria).json() == []


def test_spot_ids_match_the_app():
    path = Path(__file__).resolve().parents[2] / "mobile/web/walk/spots.json"
    assert {s["id"] for s in json.loads(path.read_text())} == SPOT_IDS
