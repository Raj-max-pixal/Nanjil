from tests.test_city_people import client, login  # noqa: F401
from tests.test_problems import crowd  # noqa: F401
from tests.test_salons import API, db, people  # noqa: F401


def test_worker_is_checked_then_booked(client, people, crowd, db):  # noqa: F811
    worker, customer, stranger = crowd
    admin = people[2]
    listing = {"category": "Plumber", "locality": "Kottar", "about": "Taps, tanks and pipe leaks.", "starting_price": 300}
    assert client.get(f"{API}/me/worker", headers=worker).json() is None
    assert client.put(f"{API}/me/worker", json={**listing, "about": "Call me on 9876543210 today"}, headers=worker).status_code == 422
    assert not client.put(f"{API}/me/worker", json=listing, headers=worker).json()["checked"]
    assert client.get(f"{API}/services/providers").json() == []
    assert client.get(f"{API}/admin/workers/pending", headers=stranger).status_code == 403
    waiting = client.get(f"{API}/admin/workers/pending", headers=admin).json()[0]["id"]
    book = {"provider_id": waiting, "service_type": "Plumber", "description": "The kitchen tap leaks.", "locality": "Kottar"}
    assert client.post(f"{API}/bookings", json=book, headers=customer).status_code == 409
    assert client.post(f"{API}/admin/workers/{waiting}/decision", json={"approve": True}, headers=admin).status_code == 204
    assert [p["id"] for p in client.get(f"{API}/services/providers").json()] == [waiting]
    assert client.post(f"{API}/bookings", json=book, headers=worker).status_code == 409
    job = client.post(f"{API}/bookings", json=book, headers=customer).json()
    worker_id = client.get(f"{API}/users/me", headers=worker).json()["id"]
    assert job["worker_user_id"] == worker_id and job["customer_name"]
    assert client.post(f"{API}/chat/{worker_id}", json={"body": "hello"}, headers=customer).status_code == 403
    assert client.patch(f"{API}/bookings/{job['id']}", json={"status": "confirmed"}, headers=worker).status_code == 200
    assert client.post(f"{API}/chat/{worker_id}", json={"body": "hello"}, headers=customer).status_code == 201
    told = lambda who: {a["title"] for a in client.get(f"{API}/alerts", headers=who).json()["items"]}  # noqa: E731
    assert told(worker) >= {"You are listed", "New job for you", "New message"}
    assert "Worker accepted" in told(customer)
    assert not client.put(f"{API}/me/worker", json={**listing, "about": "Now also motor repairs."}, headers=worker).json()["checked"]
    assert client.delete(f"{API}/me/worker", headers=worker).status_code == 204
    assert client.get(f"{API}/me/worker", headers=worker).json() is None
    assert client.get(f"{API}/bookings", headers=customer).json()[0]["provider_name"] == "Former provider"
