"""Daily presidential campaign press review for editors, never a publishing job."""
import asyncio
from datetime import datetime, timedelta, timezone
import json
import logging
from pathlib import Path
import re
import time
import unicodedata
from urllib.parse import urlsplit, urlunsplit
import xml.etree.ElementTree as ET

import httpx

from ...core import settings
from ..law.sources import PARIS, parse_date
from ..law.text import plain_text

log = logging.getLogger(__name__)
FEEDS = {
    "Franceinfo": "https://www.franceinfo.fr/politique.rss",
    "Le Monde": "https://www.lemonde.fr/politique/rss_full.xml",
    "Public Sénat": "https://www.publicsenat.fr/feed",
    "LCP": "https://lcp.fr/rss-actualites.xml",
}
TAGS = {
    "retraits": r"retrait|se retire|retire sa candidature|renonc\w*|se desiste|desistement|jette l eponge|abandonne|ne sera pas candidat\w*",
    "alliances": r"alliances?|soutien\w*|soutient|soutenir|ralli\w*|se rallie|accord electoral|coalition|union de la gauche|candidature (?:unique|commune)|fusion\w*",
    "programmes": r"programme\w*|propositions?|promesses?|mesures? phares?|projet presidentiel|devoile son projet|plan de campagne",
    "candidatures": r"candidat\w*|investiture|investi[et]?|primaire\w*|se lance|entre en campagne|se presente|se declare|brigue|en lice",
}


def categories(text: str) -> list[str]:
    value = unicodedata.normalize("NFKD", text.lower().replace("’", " ")).encode("ascii", "ignore").decode()
    value = re.sub("[^a-z0-9]+", " ", value)
    if not re.search(r"\b(?:presidentielles?|elysee|primaire\w*|campagne electorale|candidat\w*.{0,50}2027|2027.{0,50}candidat\w*)\b", value):
        return []
    return [tag for tag, terms in TAGS.items() if re.search(rf"\b(?:{terms})\b", value)]


def articles(name: str, data: bytes, now: datetime) -> list[dict]:
    if b"<!DOCTYPE" in data.upper():
        raise ValueError("DTD interdite")
    items = ET.fromstring(data).findall(".//item")
    expected = urlsplit(FEEDS[name]).hostname
    result = []
    usable = 0
    for item in items:
        title = " ".join(plain_text(item.findtext("title")).split())
        link = urlsplit((item.findtext("link") or "").strip())
        day = parse_date(item.findtext("pubDate"))
        if (not title or not day or link.scheme != "https"
                or link.netloc.lower() != expected or not link.path):
            continue
        usable += 1
        if not now - timedelta(days=90) <= day <= now + timedelta(minutes=15):
            continue
        tags = categories(title + " " + plain_text(item.findtext("description"))[:500])
        if tags:
            result.append({
                "source": name, "title": title[:400], "published_at": day.isoformat(),
                "url": urlunsplit(("https", expected, link.path.rstrip("/"), "", "")),
                "categories": tags,
            })
    if not usable:
        raise ValueError("Aucun article exploitable")
    return result


def fetch(url: str) -> bytes:
    data = bytearray()
    deadline = time.monotonic() + 30
    with httpx.stream("GET", url, timeout=10, headers={"User-Agent": "Edupo/1.0 RSS"}) as response:
        response.raise_for_status()
        for chunk in response.iter_bytes():
            if len(data) + len(chunk) > 2_000_000 or time.monotonic() > deadline:
                raise ValueError("Flux trop volumineux ou lent")
            data.extend(chunk)
    return bytes(data)


def path() -> Path:
    return Path(settings.LAW_SOURCE_CACHE_DIR) / "political-watch.json"


def read_watch() -> dict:
    try:
        return json.loads(path().read_bytes())
    except FileNotFoundError:
        return {"sources": {}, "items": [], "updated_at": None}


def collect(now: datetime | None = None) -> dict:
    import fcntl  # Linux worker, never required by the API.

    now = (now or datetime.now(timezone.utc)).astimezone(timezone.utc)
    # A day runs from 07:00 Paris to 07:00 Paris, including DST transitions.
    cycle = (now.astimezone(PARIS) - timedelta(hours=7)).date().isoformat()
    file = path()
    file.parent.mkdir(parents=True, exist_ok=True)
    with file.with_suffix(".lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        state = read_watch()
        items = {item["url"]: item for item in state["items"]}
        changed = False
        for name, url in FEEDS.items():
            source = state["sources"].setdefault(name, {"url": url})
            if source.get("cycle") == cycle:
                continue
            last = parse_date(source.get("attempted_at"))
            if last and source.get("error") and now - last < timedelta(hours=1):
                continue
            source["attempted_at"] = now.isoformat()
            changed = True
            try:
                entries = articles(name, fetch(url), now)
            except (httpx.HTTPError, ValueError, ET.ParseError, OSError) as error:
                source["error"] = type(error).__name__
                log.warning("Veille indisponible pour %s (%s)", name, source["error"])
                continue
            for entry in entries:
                items[entry["url"]] = entry
            source.update(cycle=cycle, success_at=now.isoformat(), error=None, matches=len(entries))
        if changed:
            cutoff = (now - timedelta(days=90)).isoformat()
            state["items"] = sorted(
                (item for item in items.values() if item["published_at"] >= cutoff),
                key=lambda item: item["published_at"], reverse=True,
            )[:500]
            state["updated_at"] = now.isoformat()
            temp = file.with_suffix(".tmp")
            temp.write_text(json.dumps(state, ensure_ascii=False), encoding="utf-8")
            temp.replace(file)
            log.info("Veille présidentielle du %s, %d articles en revue", cycle, len(state["items"]))
        return state


async def periodic_watch():
    while True:
        try:
            await asyncio.to_thread(collect)
        except Exception:
            log.exception("Veille interrompue, nouvel essai au prochain cycle")
        await asyncio.sleep(60)
