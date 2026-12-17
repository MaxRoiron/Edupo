"""Enrich title-only reading aids with clearly attributed official motives.

The Assembly open-data ZIP contains document identifiers, while the actual
exposé des motifs lives in each deposited document's HTML. This optional,
incremental backfill never guesses measures or replaces an editorial synopsis.
"""

from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import datetime, timedelta, timezone
from pathlib import Path
import json
import fcntl
import logging
import re
from threading import Event, Lock
import time
import unicodedata

import httpx
from sqlmodel import Session, select

from app.core.config import settings
from app.core.database import engine
from .model import Law
from .sources import walk, zip_documents
from .text import plain_text, title_based_summary

logger = logging.getLogger(__name__)
RAW_BASE = "https://www.assemblee-nationale.fr/dyn/docs/"
PRESENTATION_PREFIX = "Présentation des auteurs, d’après l’exposé des motifs déposé : "


def document_index(archive: bytes) -> dict[str, str]:
    """Map a dossier to the earliest deposited bill/proposal document."""
    choices: dict[str, tuple[str, str]] = {}
    for item in zip_documents(archive, "json/document/"):
        document = item.get("document") or {}
        if (
            str(document.get("legislature")) != str(settings.LAW_LEGISLATURE)
            or document.get("@xsi:type") != "texteLoi_Type"
            or document.get("provenance") != "Texte Déposé"
        ):
            continue
        dossier, uid = document.get("dossierRef"), document.get("uid")
        if not dossier or not uid or not re.fullmatch(r"[A-Z0-9]+", uid):
            continue
        date = ((document.get("cycleDeVie") or {}).get("chrono") or {}).get(
            "dateDepot"
        ) or "9999"
        choice = (date, uid)
        if dossier not in choices or choice < choices[dossier]:
            choices[dossier] = choice
    return {f"an:{dossier}": uid for dossier, (_, uid) in choices.items()}


SENATE_BASE = "https://www.senat.fr/leg/exposes-des-motifs/"


def senate_index(archive: bytes) -> dict[str, str]:
    choices = {}
    for item in zip_documents(archive, "json/dossierParlementaire/"):
        dossier = item.get("dossierParlementaire") or {}
        path = (dossier.get("titreDossier") or {}).get("senatChemin") or ""
        match = re.fullmatch(
            r"https?://www\.senat\.fr/dossier-legislatif/(p(?:jl|pl)\d{2}-\d+)\.html", path
        )
        if match and any(
            act.get("codeActe") == "SN1-DEPOT" and act.get("@xsi:type") == "DepotInitiative_Type"
            for act in walk(dossier.get("actesLegislatifs"))
        ):
            choices["an:" + dossier["uid"]] = "senat-" + match[1]
    return choices


def motive_url(uid: str) -> str:
    if uid.startswith("senat-"):
        return SENATE_BASE + uid.removeprefix("senat-") + "-expose.html"
    return RAW_BASE + uid + ".raw"


def motive_sentence(content: str) -> str | None:
    """Extract a short objective sentence, never an unlabelled interpretation."""
    paragraphs = plain_text(re.sub(r"[\r\n]+", " ", content)).split("\n\n")
    start = next(
        (
            index + 1
            for index, paragraph in enumerate(paragraphs)
            if re.fullmatch(r"(?i)expos[eé] des motifs", paragraph.strip())
        ),
        None,
    )
    if start is None:
        return None
    candidates = []
    for paragraph in paragraphs[start:]:
        if re.fullmatch(
            r"(?i)(?:proposition|projet) de loi(?:\s+organique)?", paragraph.strip()
        ):
            break
        clean = unicodedata.normalize(
            "NFC", re.sub(r"\(\[\d+\]\)|\[\d+\]", "", paragraph).strip()
        )
        if not 65 <= len(clean) <= 900 or clean.startswith(("Mesdames", "Messieurs")):
            continue
        for sentence in re.split(r"(?<=[.!?])\s+(?=[A-ZÀ-ÖØ-Ý])", clean):
            sentence = sentence.strip()
            if not 55 <= len(sentence) <= 480:
                continue
            if re.search(
                r"(?i)(?:premier volet constitue|article chapeau|à la hauteur de ses valeurs)",
                sentence,
            ):
                continue
            subject = re.search(
                r"(?i)\b(?:proposition de loi|projet de loi|présent texte|"
                r"l’article\s+(?:1er|premier|\d+)|article\s+(?:1er|premier|\d+)|"
                r"(?:ce|le) dispositif|(?:cette|la) mesure|ces dispositions)\b",
                sentence,
            )
            if not subject:
                continue
            action = re.search(
                r"(?i)\b(?:vise à|a pour objet|propose de|proposé (?:de|dans|par)|"
                r"prévoit|permet|crée|instaure|renforce|introduit|interdit|"
                r"ouvre|garantit|modifie|complète|étend|fixe|met en place|"
                r"supprime|autorise|consacre|facilite|améliore|reconnaît|"
                r"reprend|clarifie|conforte|rend possible|entend|"
                r"invite .{0,70} à|ont choisi de)\b",
                sentence,
            )
            if not action:
                continue
            lowered = sentence.lower()
            score = 3
            if subject.start() < 32 and action.start() > subject.start():
                score += 8
            if any(
                expression in lowered
                for expression in (
                    "la présente proposition de loi",
                    "cette proposition de loi",
                    "le présent projet de loi",
                    "ce projet de loi",
                    "le présent texte",
                )
            ):
                score += 4
            if re.search(r"(?i)\b(?:l’article|article)\s+(?:1er|premier|\d+)", sentence):
                score += 1
            # Prefer a focused measure over contextual or rhetorical prose.
            candidates.append((score, -len(sentence), sentence))
    if not candidates:
        return None
    return max(candidates)[2]


def _official_motive(
    uid: str, stop: Event, failures: dict, failure_lock: Lock, client: httpx.Client
) -> tuple[str | None, str, str | None]:
    url = motive_url(uid)
    if stop.is_set():
        return None, url, "deferred"
    cache = Path(settings.LAW_SOURCE_CACHE_DIR) / f"motive-{uid}.html"
    try:
        if cache.exists():
            content = cache.read_text(encoding="utf-8")
        else:
            started = time.monotonic()
            with client.stream("GET", url) as response:
                if response.status_code in (429, 503):
                    stop.set()
                    return None, url, "rate_limited"
                response.raise_for_status()
                chunks, size = [], 0
                for chunk in response.iter_bytes():
                    size += len(chunk)
                    if size > 8 * 1024 * 1024:
                        raise ValueError("Document officiel trop volumineux")
                    if time.monotonic() - started > 45:
                        raise TimeoutError("Document officiel trop lent")
                    chunks.append(chunk)
                content = b"".join(chunks).decode(
                    response.encoding or "utf-8", errors="replace"
                )
            cache.parent.mkdir(parents=True, exist_ok=True)
            cache.write_text(content, encoding="utf-8")
        return motive_sentence(content), url, None
    except (httpx.HTTPError, OSError, ValueError) as error:
        if isinstance(error, httpx.HTTPStatusError) and error.response.status_code == 404:
            logger.info("Document officiel absent pour %s", uid)
            return None, url, "not_found"
        if isinstance(error, (httpx.ConnectError, httpx.TimeoutException, TimeoutError)):
            with failure_lock:
                failures["transient"] += 1
                if failures["transient"] >= 6:
                    stop.set()
        logger.warning("Exposé indisponible pour %s : %s", uid, error)
        return (
            None,
            url,
            "timeout"
            if isinstance(error, (httpx.ConnectError, httpx.TimeoutException, TimeoutError))
            else "unavailable",
        )


def backfill_official_motives(limit: int | None = 100) -> dict[str, int]:
    """Fill only generic Assembly descriptions, in small durable batches."""
    folder = Path(settings.LAW_SOURCE_CACHE_DIR)
    folder.mkdir(parents=True, exist_ok=True)
    with (folder / "motive-backfill.lock").open("a") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return {"busy": 1}
        return _run_backfill(limit)


def _run_backfill(limit: int | None) -> dict[str, int]:
    archive = Path(settings.LAW_SOURCE_CACHE_DIR) / f"{settings.LAW_LEGISLATURE}-dossiers"
    if not archive.exists():
        return {"eligible": 0, "with_document": 0, "enriched": 0, "unavailable": 0, "rate_limited": 0, "deferred": 0}
    data = archive.read_bytes()
    index = {**document_index(data), **senate_index(data)}
    attempts_path = Path(settings.LAW_SOURCE_CACHE_DIR) / "motive-attempts.json"
    try:
        attempts = json.loads(attempts_path.read_text()) if attempts_path.exists() else {}
    except (ValueError, OSError):
        attempts = {}
    now = datetime.now(timezone.utc)

    def save_attempts() -> None:
        temporary = attempts_path.with_suffix(".tmp")
        temporary.write_text(json.dumps(attempts, ensure_ascii=False), encoding="utf-8")
        temporary.replace(attempts_path)

    def due(uid: str) -> bool:
        entry = attempts.get(uid)
        if not entry:
            return True
        try:
            last = datetime.fromisoformat(entry["at"])
        except (KeyError, TypeError, ValueError):
            return True
        delay = (
            timedelta(days=7)
            if entry.get("reason") in ("no_objective", "not_found")
            else timedelta(hours=1)
        )
        return now - last >= delay

    with Session(engine) as session:
        query = (
            select(Law)
            .where(Law.source == "assemblee", Law.description.startswith("Repère de lecture :"))
            .order_by(Law.is_active.desc(), Law.activity_at.desc(), Law.id.desc())
        )
        laws = session.exec(query).all()
        eligible = len(laws)
        work = [
            (law.id, uid)
            for law in laws
            if (uid := index.get(law.source_key)) is not None and due(uid)
        ]
        if limit is not None:
            work = work[:limit]
        with_document = len(work)
        enriched = unavailable = rate_limited = deferred = processed = 0
        stop = Event()
        failures = {"transient": 0}
        failure_lock = Lock()
        with httpx.Client(
            timeout=12,
            follow_redirects=True,
            limits=httpx.Limits(max_connections=8, max_keepalive_connections=8),
            headers={"User-Agent": "Edupo/1.0 (education citoyenne; official open data)"},
        ) as client, ThreadPoolExecutor(max_workers=8) as executor:
            futures = {
                executor.submit(
                    _official_motive, uid, stop, failures, failure_lock, client
                ): (law_id, uid)
                for law_id, uid in work
            }
            for future in as_completed(futures):
                processed += 1
                law_id, uid = futures[future]
                sentence, url, reason = future.result()
                if reason == "deferred":
                    deferred += 1
                    continue
                if reason in ("rate_limited", "timeout"):
                    attempts[uid] = {"at": now.isoformat(), "reason": reason}
                    if reason == "rate_limited":
                        rate_limited += 1
                    else:
                        unavailable += 1
                    if processed % 50 == 0:
                        session.commit()
                        save_attempts()
                    continue
                if not sentence:
                    unavailable += 1
                    attempts[uid] = {"at": now.isoformat(), "reason": "no_objective" if reason is None else reason}
                    if processed % 50 == 0:
                        session.commit()
                        save_attempts()
                    continue
                law = session.get(Law, law_id)
                if law is None or not law.description.startswith("Repère de lecture :"):
                    continue
                law.description = PRESENTATION_PREFIX + sentence
                law.description_source_url = url
                session.add(law)
                enriched += 1
                if enriched % 25 == 0:
                    session.commit()
                    logger.info("Exposés enrichis : %s/%s", enriched, with_document)
                if processed % 50 == 0:
                    session.commit()
                    save_attempts()
        session.commit()
    save_attempts()
    return {
        "eligible": eligible,
        "with_document": with_document,
        "enriched": enriched,
        "unavailable": unavailable,
        "rate_limited": rate_limited,
        "deferred": deferred,
    }


def recheck_enriched_descriptions() -> dict[str, int]:
    """Revalidate cached extracts after a stricter selection rule is released."""
    checked = revised = downgraded = missing_cache = 0
    with Session(engine) as session:
        laws = session.exec(
            select(Law).where(Law.description.startswith(PRESENTATION_PREFIX))
        ).all()
        for law in laws:
            url = law.description_source_url or ""
            uid = url.removeprefix(RAW_BASE).removesuffix(".raw")
            if url.startswith(SENATE_BASE):
                uid = "senat-" + url.removeprefix(SENATE_BASE).removesuffix("-expose.html")
            if not re.fullmatch(r"(?:[A-Z0-9]+|senat-p(?:jl|pl)\d{2}-\d+)", uid):
                missing_cache += 1
                continue
            cache = Path(settings.LAW_SOURCE_CACHE_DIR) / f"motive-{uid}.html"
            if not cache.exists():
                missing_cache += 1
                continue
            checked += 1
            sentence = motive_sentence(cache.read_text(encoding="utf-8"))
            if sentence is None:
                law.description = title_based_summary(
                    law.official_title or law.title, law.status
                )
                law.description_source_url = law.source_url
                downgraded += 1
            else:
                next_description = PRESENTATION_PREFIX + sentence
                if law.description != next_description:
                    law.description = next_description
                    revised += 1
            session.add(law)
            if checked % 100 == 0:
                session.commit()
        session.commit()
    return {
        "checked": checked,
        "revised": revised,
        "downgraded": downgraded,
        "missing_cache": missing_cache,
    }


if __name__ == "__main__":
    import argparse

    parser = argparse.ArgumentParser(description="Enrichir les repères des lois")
    parser.add_argument("--all", action="store_true", help="Traiter tous les dossiers")
    parser.add_argument("--limit", type=int, default=100)
    parser.add_argument("--recheck", action="store_true")
    args = parser.parse_args()
    if args.recheck:
        print(recheck_enriched_descriptions())
    else:
        print(backfill_official_motives(None if args.all else args.limit))
