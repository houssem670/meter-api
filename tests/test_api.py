from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def test_health():
    r = client.get("/health")
    assert r.status_code == 200
    assert r.json() == {"status": "ok"}


def test_ready():
    assert client.get("/ready").json() == {"status": "ready"}


def test_create_and_get_reading():
    r = client.post("/readings", json={"meter_id": "M-001", "kwh": 12.5})
    assert r.status_code == 201
    rid = r.json()["id"]
    got = client.get(f"/readings/{rid}")
    assert got.status_code == 200
    assert got.json()["meter_id"] == "M-001"


def test_invalid_reading_rejected():
    r = client.post("/readings", json={"meter_id": "M-001", "kwh": -1})
    assert r.status_code == 422


def test_unknown_reading_404():
    assert client.get("/readings/999999").status_code == 404
