import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.core import settings
from app.main import configure_cors


def cors_client(monkeypatch, *, local, origins):
    monkeypatch.setattr(settings, "ALLOW_LOCAL_DEV_ORIGINS", local)
    monkeypatch.setattr(settings, "CORS_ORIGINS", origins)
    app = FastAPI()
    configure_cors(app)
    return TestClient(app)


@pytest.mark.parametrize("origin", [
    "http://localhost:39559", "http://127.0.0.1:51510", "http://[::1]:12345",
])
def test_flutter_dev_origin(monkeypatch, origin):
    client = cors_client(monkeypatch, local=True, origins=[])
    response = client.get("/openapi.json", headers={"Origin": origin})
    assert response.headers["access-control-allow-origin"] == origin
    assert "X-Edupo-Feed" in response.headers["access-control-expose-headers"]
    preflight = client.options("/law", headers={
        "Origin": origin,
        "Access-Control-Request-Method": "GET",
        "Access-Control-Request-Headers": "authorization,content-type",
    })
    assert preflight.status_code == 200
    assert preflight.headers["access-control-allow-origin"] == origin


@pytest.mark.parametrize("origin", [
    "http://localhost.example.org:39559", "http://127.0.0.1.example.org", "null",
])
def test_dev_rejects_nonlocal_origins(monkeypatch, origin):
    client = cors_client(monkeypatch, local=True, origins=[])
    response = client.get("/openapi.json", headers={"Origin": origin})
    assert "access-control-allow-origin" not in response.headers


def test_explicit_origins_only_outside_dev(monkeypatch):
    allowed = "https://app.example.org"
    client = cors_client(monkeypatch, local=False, origins=[allowed])
    local = client.get("/openapi.json", headers={"Origin": "http://localhost:39559"})
    assert "access-control-allow-origin" not in local.headers
    response = client.get("/openapi.json", headers={"Origin": allowed})
    assert response.headers["access-control-allow-origin"] == allowed
