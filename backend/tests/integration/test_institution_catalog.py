import json
from importlib import import_module


def test_versioned_catalog_live_reload_and_validation(client, tmp_path, monkeypatch):
    router = import_module("app.modules.institution.router")
    data = client.get("/catalog/institutions").json()
    assert [len(c["territories"]) for c in data["countries"]] == [18, 50]
    file = tmp_path / "catalog.json"
    monkeypatch.setattr(router, "CATALOG", file)
    data["revision"] += 1
    fr = data["countries"][0]
    fr["headline"] = "Mise à jour"
    file.write_text(json.dumps(data))
    assert client.get("/catalog/institutions").json() == data
    for field, value in [("levels", []), ("territories", fr["territories"][1:]),
                         ("sources", [{"url": "http://example.test", "label": "Test"}])]:
        file.write_text(json.dumps({**data, "countries": [{**fr, field: value}, data["countries"][1]]}))
        assert client.get("/catalog/institutions").status_code == 503
    fr["quizzes"][0]["correct"] = 999
    file.write_text(json.dumps(data))
    assert client.get("/catalog/institutions").status_code == 503
