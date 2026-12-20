import pytest

from app.modules.political_party import services
from app.modules.law.assembly_votes import assembly_vote_result


def test_public_editions_and_versioned_images(client):
    parties = client.get("/catalog/parties").json()
    games = client.get("/catalog/games").json()
    assert games["topics"] and games["packs"]
    photos = services.validate_parties(parties)
    services.validate_games(games, {p["id"] for p in parties["parties"]})
    for name, media in photos.items():
        response = client.get(f"/catalog/portraits/{name}", params={"version": media["version"]})
        assert response.status_code == (404 if "à vérifier" in media["license"] else 200)
    assert client.get(f"/catalog/portraits/{name}?version=old").status_code == 404
    assert client.get("/catalog/portraits/games.json?version=old").status_code == 404
    parties["parties"][0]["proposals"][0]["sourceIds"] = ["unknown"]
    with pytest.raises(ValueError):
        services.validate_parties(parties)
    first = next(iter(games["packs"].values()))[0]
    first["tags"] = ["unknown"]
    with pytest.raises(ValueError):
        services.validate_games(games, set())


def test_compact_ballot_preserves_counts_without_recounting_abstentions():
    group = {"organeRef": "G1", "nombreMembresGroupe": "4", "vote": {
        "decompteVoix": {"pour": "1", "abstentions": "2", "nonVotantsVolontaires": "2"}
    }}
    ballot = {
        "ventilationVotes": {"organe": {"groupes": {"groupe": [group]}}},
        "syntheseVote": {"nombreVotants": "3", "decompte": {
            "pour": "1", "abstentions": "2", "nonVotants": "1"
        }},
    }
    result = assembly_vote_result(ballot, {}, compact=True)
    assert "votes" not in result
    assert result["summary"] == assembly_vote_result(ballot, {})["summary"]
    assert result["summary"]["declaredNonVoters"] == 1
    assert result["summary"]["seatsWithoutVote"] == 574
    assert result["groups"][0]["seatsWithoutVote"] == 1


def test_terms_version_matches_consent(auth_user):
    edition = auth_user.get("/catalog/legal").json()
    assert edition["version"] == auth_user.get("/me/consents").json()["version"]
    assert edition["sections"]["Opinions politiques"]
    assert auth_user.put("/me/consents/opinions", json={
        "version": "2000-01-01", "granted": True,
    }).status_code == 409


def test_dedicated_refresh_is_durable_and_coalesced(auth_admin, monkeypatch):
    from app.modules.law import refresh
    monkeypatch.setattr(refresh.settings, "LAW_SYNC_DEDICATED", True)
    path = "/admin/law/resync-voted"
    first = auth_admin.post(path)
    assert first.status_code == 202 and first.json()["status"] == "queued"
    assert auth_admin.post(path).json() == first.json()
    stamp = refresh.claim()
    assert stamp is not None and refresh.claim() is None
    assert auth_admin.post(path).json()["status"] == "running"
    restarted = refresh.claim(recover=True)
    refresh.finish(stamp, "failed")
    refresh.finish(restarted, "ok")
    assert auth_admin.post(path).json()["status"] == "ok"
    data = auth_admin.get("/admin/political-watch").json()
    assert data["laws"]["request"]["status"] == "ok"
    assert data["laws"]["feeds"]["sync"]["stale"]
    assert all(data["editions"].values())
