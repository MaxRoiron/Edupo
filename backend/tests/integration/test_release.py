from sqlalchemy.exc import OperationalError
from sqlmodel import select

from app.core import settings, engine
from app.modules import Country, Domain, Law, PoliticalParty, PartyVote, UserVote
from app.modules.consents import ConsentEvent, VERSION
from app.modules.user_saved_law.model import UserSavedLaw

GRANT = {"version": VERSION, "granted": True}
REVOKE = {"version": VERSION, "granted": False}


def make_laws(session, count=1):
    country = Country(name="France", iso_code="FR")
    domain = Domain(name="Général")
    session.add_all([country, domain])
    session.flush()
    laws = [Law(country_id=country.id, domain_id=domain.id, title=f"Loi {i}",
                description="Résumé", status="pending") for i in range(count)]
    session.add_all(laws)
    session.commit()
    return laws


def test_registration_requires_current_terms_without_implicit_opinion_consent(client):
    form = dict(email="alice@example.org", username="Alice", password="test-phrase-123")
    assert client.post("/register", json=form).status_code == 422
    form["terms_version"] = VERSION
    for pw in ["test-9xy", "é" * 37]:
        response = client.post("/register", json={**form, "password": pw})
        assert response.status_code == 422 and pw not in response.text
    token = client.post("/register", json=form).json()["access_token"]
    client.headers["Authorization"] = f"Bearer {token}"
    state = client.get("/me/consents").json()
    assert state["terms"] and not state["opinions"] and not state["matching"]
    event = client.get("/me/export").json()["consents"][0]
    assert event["purpose"] == "terms" and event["recorded_at"] and event["version"] == VERSION


def test_private_choices_withdrawal_and_deletion(auth_user, session, monkeypatch):
    monkeypatch.setattr(settings, "MATCHING_ENABLED", True)
    monkeypatch.setattr(settings, "MATCH_MIN_VOTES", 2)
    laws = make_laws(session, 2)
    party = PoliticalParty(country_id=laws[0].country_id, name="Essai")
    session.add(party)
    session.commit()
    client = auth_user
    vote = "/law/%s/my-vote" % laws[0].id
    assert client.put(vote, json={"position":"pour"}).status_code == 403
    assert client.get("/me/stats/match").status_code == 403
    assert client.put("/me/consents/matching", json=GRANT).status_code == 403
    assert client.put("/me/consents/opinions", json={**GRANT,"version":"old"}).status_code == 409
    assert client.put("/me/consents/opinions", json=GRANT).json()["opinions"]
    assert client.get("/me/stats/match").status_code == 403
    assert client.put("/me/consents/matching", json=GRANT).status_code == 200
    for index, law in enumerate(laws):
        assert client.put(f"/law/{law.id}/my-vote", json={"position":"pour"}).status_code == 200
        choice = session.exec(select(UserVote).where(UserVote.law_id == law.id)).one()
        session.add(PartyVote(law_id=law.id, party_id=party.id, position_id=choice.position_id))
        session.commit()
        results = client.get("/me/stats/match").json()
        if not index:
            assert results == []
    assert results[0]["common_votes_count"] == 2 and results[0]["match_percentage"] == 100
    assert client.put("/me/consents/matching", json=REVOKE).status_code == 200
    assert client.get("/me/stats/match").status_code == 403
    assert len(client.get("/me/votes").json()) == 2
    first = client.get("/me/votes?limit=1").json()
    second = client.get("/me/votes?limit=1&offset=1").json()
    assert len(first) == len(second) == 1 and first != second
    assert client.patch(f"/law/{laws[0].id}/saved-state", json={"favorite":True}).status_code == 200
    assert client.delete(vote).status_code == 204
    assert client.get(vote).json()["position"] is None
    assert client.put(vote, json={"position":"pour"}).status_code == 200
    assert client.put("/me/consents/matching", json=GRANT).status_code == 200
    export = client.get("/me/export")
    assert "no-store" in export.headers["cache-control"]
    assert "hashed_password" not in export.text
    assert len(export.json()["votes"]) == 2 and len(export.json()["saved_laws"]) == 1
    state = client.put("/me/consents/opinions", json=REVOKE).json()
    assert not state["opinions"] and not state["matching"] and not state["has_votes"]
    assert client.get("/me/votes").json() == []
    assert client.get("/me/saved-laws").json()[0]["favorite"]
    assert client.put(vote, json={"position":"contre"}).status_code == 403
    assert client.delete("/me").status_code == 200
    assert client.get("/me").status_code == 401
    assert session.exec(select(ConsentEvent)).all() == []
    assert session.exec(select(UserSavedLaw)).all() == []


def test_profile_null_clears_but_omission_preserves(auth_user):
    assert auth_user.post("/me/data", json={"age":26, "phone_number":"0000"}).status_code == 201
    data = auth_user.patch("/me/data", json={"age":None}).json()
    assert data["age"] is None and data["phone_number"] == "0000"
    assert auth_user.patch("/me/data", json={"phone_number":None}).status_code == 200
    assert auth_user.get("/me/data").json()["phone_number"] is None


def test_public_cache_and_private_routes(client, session, test_user):
    law = make_laws(session)[0]
    from app.modules.law.model import LawSyncState
    session.add(LawSyncState(source="sync", error="upstream offline"))
    session.commit()
    assert client.get("/law").headers["X-Edupo-Feed"] == "partial"
    assert client.post("/law/sync").status_code in (404, 405)
    assert "public" in client.get("/law").headers["cache-control"]
    assert "public" in client.get(f"/law/{law.id}").headers["cache-control"]
    for path in ["/me", f"/law/{law.id}/my-vote", f"/law/{law.id}/saved-state"]:
        assert "no-store" in client.get(path).headers["cache-control"]
    assert "no-store" in client.get("/law",headers={"Authorization":"Bearer example"}).headers["cache-control"]
    assert "access-control-allow-origin" not in client.get("/law",headers={"Origin":"https://example.invalid"}).headers


def test_health_fails_closed(client, monkeypatch):
    assert client.get("/health").status_code == 200
    def offline():
        raise OperationalError(None, None, Exception())
    monkeypatch.setattr(engine, "connect", offline)
    assert client.get("/health").status_code == 503
    assert client.get("/live").status_code == 200


def test_rate_limit(client, monkeypatch):
    from app.core import rate_limit
    from collections import OrderedDict
    monkeypatch.setattr(rate_limit, "_recent", OrderedDict())
    monkeypatch.setattr(settings, "AUTH_REQUESTS_PER_MINUTE", 1)
    assert client.post("/login",json={"email":"unknown","password":"unknown"}).status_code == 401
    assert client.post("/register",json={}).status_code == 429


def test_overview_counts_all_pages_and_excludes_undated_from_week(auth_user, session, test_user):
    from datetime import datetime, timedelta
    from app.modules import Vote

    laws = make_laws(session, 57)
    position = Vote(position="pour")
    session.add(position)
    session.flush()
    start = datetime(2026, 12, 14)
    for i, law in enumerate(laws):
        stamp = start + timedelta(hours=i) if i < 55 else (start + timedelta(days=7) if i == 55 else None)
        session.add(UserVote(law_id=law.id, user_id=test_user.id, position_id=position.id, voted_at=stamp))
    session.commit()
    path = "/me/votes?overview=true"
    page = auth_user.get(path).json()
    assert page["total"] == 57 and page["has_undated"] and len(page["items"]) == 50
    week = path + "&since=2026-12-14T00:00:00Z&until=2026-12-21T00:00:00Z"
    first = auth_user.get(week).json()
    rest = auth_user.get(week + "&offset=50").json()
    assert first["total"] == rest["total"] == 55 and len(rest["items"]) == 5
    assert {i["law_id"] for i in first["items"] + rest["items"]} == {law.id for law in laws[:55]}
    assert auth_user.get("/stats/laws").json() == {"total": 57, "by_status": {"pending": 57}}
    assert auth_user.get(f"/stats/laws/{laws[0].id}").json()["reading_count"] == 0
