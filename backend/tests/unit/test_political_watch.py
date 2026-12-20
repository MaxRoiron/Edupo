from datetime import datetime, timedelta, timezone

import pytest

from app.modules.political_party import watch


@pytest.mark.parametrize("text,tag", [
    ("Présidentielle, elle déclare sa candidature", "candidatures"),
    ("Il se retire de la présidentielle", "retraits"),
    ("Course à l’Élysée, elle se rallie à X", "alliances"),
    ("Présidentielle 2027, les propositions des candidats", "programmes"),
])
def test_press_review_topics(text, tag):
    assert tag in watch.categories(text)
    assert not watch.categories("Retrait d’un amendement au budget 2027")


def test_daily_watch_retries_failed_sources_only(tmp_path, monkeypatch, auth_admin):
    monkeypatch.setattr(watch, "path", lambda: tmp_path / "review.json")
    monkeypatch.setattr(watch, "FEEDS", {"A": "https://a.fr/feed", "B": "https://b.fr/feed"})
    now = datetime(2026, 7, 1, 4, 59, tzinfo=timezone.utc)
    calls = []

    def feed(url):
        calls.append(url)
        if url.startswith("https://b") and len(calls) == 2:
            return b"invalid"
        return ("<rss><channel>" + "".join(
            f"<item><title>Présidentielle, retrait du candidat</title><link>https://{domain}/a?utm_id={i}</link>"
            "<description>Article non stocké</description><pubDate>2026-06-30T00:00:00Z</pubDate></item>"
            for i, domain in enumerate(["a.fr", "b.fr", "a.fr", "evil.org"])
        ) + "</channel></rss>").encode()

    monkeypatch.setattr(watch, "fetch", feed)
    assert len(watch.collect(now)["items"]) == 1
    watch.collect(now)
    assert len(calls) == 2
    watch.collect(now + timedelta(minutes=2))  # 07:01 Paris, failed source still in cooldown
    assert len(calls) == 3
    state = watch.collect(now + timedelta(hours=1))
    assert len(calls) == 4 and len(state["items"]) == 2
    assert not any(s["error"] for s in state["sources"].values())
    response = auth_admin.get("/admin/political-watch?category=retraits")
    assert response.headers["cache-control"] == "private, no-store"
    assert len(response.json()["items"]) == 2 and "non stocké" not in response.text
    assert auth_admin.get("/admin/political-watch?category=alliances").json()["items"] == []
    monkeypatch.setattr(watch, "fetch", lambda url: b"<html/>")
    assert len(watch.collect(now + timedelta(days=2))["items"]) == 2


def test_non_admin_cannot_read_press_review(auth_user):
    assert auth_user.get("/admin/political-watch").status_code == 403
    auth_user.headers.clear()
    assert auth_user.get("/admin/political-watch").status_code == 401
