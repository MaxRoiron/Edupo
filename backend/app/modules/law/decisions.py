"""Only an explicit Assembly decision is evidence of adoption under art. 49.3."""

from datetime import date, datetime, timezone
from pathlib import Path
import re

import httpx

from .text import normalized_subject, plain_text, title_based_summary

MONTHS = "janvier février mars avril mai juin juillet août septembre octobre novembre décembre".split()


def french_date(value: str) -> date | None:
    match = re.fullmatch(r"(\d{1,2})(?:er)? (\w+) (\d{4})", value.lower())
    if not match:
        return None
    try:
        return date(int(match[3]), MONTHS.index(match[2]) + 1, int(match[1]))
    except ValueError:
        return None


def reading_label(title: str) -> str | None:
    match = re.search(
        r"\b((?:première|deuxième|seconde|troisième|nouvelle|dernière) lecture"
        r"|lecture (?:définitive|unique)|commission mixte paritaire)\b", title, re.I
    )
    return match[1].lower() if match else None


def final_motion_subject(scrutin: dict) -> str | None:
    if (scrutin.get("typeVote") or {}).get("codeTypeVote") != "MOC":
        return None
    if not re.search(r"49\s*,?\s*alinéa\s*3\b|49\.3\b", scrutin.get("titre") or "", re.I):
        return None
    dossier = (scrutin.get("objet") or {}).get("dossierLegislatif") or {}
    title = " ".join((dossier.get("libelle") or "").split())
    match = re.search(
        r"sur le vote,? en lecture définitive,? (?:du|de la) ((?:projet|proposition) de loi .+)$",
        title, re.I,
    )
    return normalized_subject(match[1]) if match else None


def confirmed_final_decision(page: str, day: date) -> bool:
    text = " ".join(plain_text(page).replace("’", "'").split())
    for match in re.finditer(
        r"considéré(?:e)? comme adopté(?:e)? par l'Assemblée nationale en application "
        r"de l'article 49,? alinéa 3[^.]{0,100}?(?:lecture définitive|article 45,? alinéa 4)"
        r"[^.]{0,55}? le (\d{1,2}(?:er)? \w+ \d{4}),? T\.A\. n[°º]\s*\d+", text, re.I
    ):
        if french_date(match[1]) == day:
            return True
    return False


def complete_decisions(records, folder: Path, *, offline=False) -> int:
    """Bridge lagging open data with dated, final T.A. on the same dossier."""
    missing = 0
    for record in records.values():
        day = record.confirmation_day
        if not day:
            continue
        if not re.fullmatch(r"an:DLR\d+L\d+N\d+", record.key) or not re.fullmatch(
            r"https://www\.assemblee-nationale\.fr/dyn/\d+/dossiers/[\w-]+", record.source_url
        ):
            missing += 1
            continue
        path = folder / f"decision-{record.key[3:]}-{day}.html"
        try:
            if path.is_file():
                page = path.read_text(encoding="utf8")
            elif offline:
                missing += 1
                continue
            else:
                with httpx.stream("GET", record.source_url, timeout=10) as response:
                    response.raise_for_status()
                    data = bytearray()
                    for chunk in response.iter_bytes():
                        if len(data) + len(chunk) > 4_000_000:
                            raise ValueError("Dossier trop volumineux")
                        data.extend(chunk)
                    page = data.decode("utf8")
            if not confirmed_final_decision(page, day):
                missing += 1
                continue
            if not path.exists():
                path.with_suffix(".tmp").write_text(page, encoding="utf8")
                path.with_suffix(".tmp").replace(path)
        except (httpx.HTTPError, OSError, ValueError):
            missing += 1
            continue
        record.stage = "adoption_49_3"
        record.stage_date = day
        record.status = "adopted"
        record.vote_date = None
        record.historical_only = True
        if record.description.startswith("Repère de lecture :"):
            record.description = title_based_summary(record.official_title, record.status)
        record.scheduled_date = record.scheduled_event = None
        record.activity_at = datetime(day.year, day.month, day.day, tzinfo=timezone.utc)
    return missing
