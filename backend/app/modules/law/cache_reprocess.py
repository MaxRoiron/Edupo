"""Reapply already committed official snapshots after an editorial parser update.

This never claims a fresh download. It is useful when the upstream ZIP is
temporarily too slow while its previously verified snapshot remains available.
"""

from datetime import datetime, timezone
import hashlib
from pathlib import Path
import httpx

from sqlmodel import Session

from app.core.config import settings
from app.core.database import engine
from .model import LawSyncState
from .repository import persist_records
from .decisions import complete_decisions
from .sources import PARIS, apply_agenda, merge_rss, parse_dossiers, parse_rss, parse_scrutins
from .scraper import source_urls


def reprocess_committed_cache(refresh_rss: bool = False) -> dict:
    folder = Path(settings.LAW_SOURCE_CACHE_DIR)
    with Session(engine) as session:
        contents = {}
        for name in ("dossiers", "scrutins", "rss", "agenda"):
            path = folder / f"{settings.LAW_LEGISLATURE}-{name}"
            state = session.get(LawSyncState, name)
            if name == "agenda" and state is None:
                continue
            if not path.exists() or state is None:
                raise RuntimeError(f"Snapshot officiel non disponible : {name}")
            content = path.read_bytes()
            if hashlib.sha256(content).hexdigest() != state.content_hash:
                raise RuntimeError(f"Snapshot officiel non validé : {name}")
            contents[name] = content
        rss_response = None
        if refresh_rss:
            with httpx.Client(timeout=20, follow_redirects=True) as client:
                rss_response = client.get(
                    source_urls()["rss"],
                    headers={"User-Agent": "Edupo/1.0 (education citoyenne; official open data)"},
                )
                rss_response.raise_for_status()
                if len(rss_response.content) > 2 * 1024 * 1024:
                    raise ValueError("Flux officiel trop volumineux")
                parse_rss(rss_response.content)
                contents["rss"] = rss_response.content
        records, references = parse_dossiers(
            contents["dossiers"], settings.LAW_LEGISLATURE
        )
        parse_scrutins(
            contents["scrutins"], records, references, settings.LAW_LEGISLATURE
        )
        complete_decisions(records, folder, offline=True)
        rss = parse_rss(contents["rss"])
        links = {}
        for entry in rss:
            path = folder / (
                "article-" + hashlib.sha256(entry.source_url.encode()).hexdigest()
            )
            links[entry.key] = set(path.read_text().splitlines()) if path.exists() else set()
        merge_rss(records, rss, links)
        if "agenda" in contents:
            apply_agenda(contents["agenda"], records, datetime.now(PARIS).date())
        result = persist_records(session, records, datetime.now(timezone.utc))
        if rss_response is not None:
            state = session.get(LawSyncState, "rss")
            state.content_hash = hashlib.sha256(contents["rss"]).hexdigest()
            state.etag = rss_response.headers.get("etag")
            state.modified = rss_response.headers.get("last-modified")
            state.last_success_at = state.last_attempt_at = datetime.now(timezone.utc)
            state.error = None
            session.add(state)
        session.commit()
        if rss_response is not None:
            target = folder / f"{settings.LAW_LEGISLATURE}-rss"
            temporary = target.with_suffix(".tmp")
            temporary.write_bytes(contents["rss"])
            temporary.replace(target)
        result["snapshot_success_at"] = {
            name: session.get(LawSyncState, name).last_success_at.isoformat()
            for name in contents
        }
        return result


if __name__ == "__main__":
    import argparse

    parser = argparse.ArgumentParser()
    parser.add_argument("--refresh-rss", action="store_true")
    args = parser.parse_args()
    print(reprocess_committed_cache(refresh_rss=args.refresh_rss))
