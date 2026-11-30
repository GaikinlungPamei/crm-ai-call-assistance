from fastapi.testclient import TestClient

from app.main import app


def test_health():
    assert TestClient(app).get("/health").json() == {"ok": True}


def test_leads_need_login():
    assert TestClient(app).get("/leads").status_code == 401
