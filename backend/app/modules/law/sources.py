"""Official-source adapters. No network or database work during parsing."""

from dataclasses import dataclass, field
from datetime import date, datetime, timezone
from zoneinfo import ZoneInfo
from email.utils import parsedate_to_datetime
from html.parser import HTMLParser
import io
import json
import re
import zipfile
import xml.etree.ElementTree as ET
from .decisions import final_motion_subject, french_date, reading_label
from .text import (
    canonical_url,
    plain_text,
    normalized_subject,
    subject_title,
    relevance_score,
    title_based_summary,
)


@dataclass
class LawRecord:
    key: str
    official_title: str
    source_url: str
    source: str
    status: str = "pending"
    description: str = ""
    vote_date: datetime | None = None
    published_at: datetime | None = None
    activity_at: datetime | None = None
    scrutins: list[dict] = field(default_factory=list)
    aliases: set[str] = field(default_factory=set)
    description_source_url: str | None = None
    stage: str | None = None
    stage_date: date | None = None
    scheduled_event: str | None = None
    scheduled_date: date | None = None
    confirmation_day: date | None = None
    reading_code: str | None = None
    historical_only: bool = False


PARIS = ZoneInfo("Europe/Paris")
STAGES = {
    "DepotInitiative_Type": "filed",
    "DepotInitiativeNavette_Type": "transmitted",
    "SaisieComFond_Type": "committee_referred",
    "SaisieComAvis_Type": "committee_referred",
    "NominRapporteurs_Type": "rapporteur",
    "DiscussionCommission_Type": "committee",
    "DepotRapport_Type": "report",
    "DiscussionSeancePublique_Type": "plenary",
    "RenvoiCMP_Type": "joint_committee",
    "SaisineConseilConstit_Type": "constitutional_review",
    "ConclusionEtapeCC_Type": "constitutional_decision",
    "Promulgation_Type": "promulgated",
    "RetraitInitiative_Type": "withdrawn",
}


def _stage(act: dict) -> str | None:
    kind = act.get("@xsi:type")
    if kind == "Decision_Type":
        code = act.get("codeActe") or ""
        if code.endswith("-DEBATS-DEC"):
            if code.startswith("AN"):
                return "assembly_decision"
            if code.startswith("SN"):
                return "senate_decision"
    return STAGES.get(kind)


def parse_date(value: str | None) -> datetime | None:
    if not value:
        return None
    try:
        date = datetime.fromisoformat(value.replace("Z", "+00:00"))
    except ValueError:
        try:
            date = parsedate_to_datetime(value)
        except (ValueError, TypeError):
            return None
    return (
        date.replace(tzinfo=timezone.utc)
        if date.tzinfo is None
        else date.astimezone(timezone.utc)
    )


def as_list(value) -> list:
    return value if isinstance(value, list) else [value] if value else []


def walk(value):
    if isinstance(value, dict):
        yield value
        for child in value.values():
            yield from walk(child)
    elif isinstance(value, list):
        for child in value:
            yield from walk(child)


def zip_documents(content: bytes, prefix: str = "json/"):
    with zipfile.ZipFile(io.BytesIO(content)) as archive:
        if sum(info.file_size for info in archive.infolist()) > 512 * 1024 * 1024:
            raise ValueError("Archive officielle trop volumineuse")
        for name in archive.namelist():
            if name.startswith(prefix) and name.endswith(".json"):
                yield json.loads(archive.read(name))


def parse_dossiers(
    content: bytes, legislature: int, *, today: date | None = None
) -> tuple[dict[str, LawRecord], dict[str, str]]:
    today = today or datetime.now(PARIS).date()
    records: dict[str, LawRecord] = {}
    votes: dict[str, str] = {}
    for document in zip_documents(content, "json/dossierParlementaire/"):
        dossier = document.get("dossierParlementaire") or {}
        if dossier.get("@xsi:type") != "DossierLegislatif_Type":
            continue
        uid = dossier.get("uid")
        title = plain_text((dossier.get("titreDossier") or {}).get("titre"))
        if not uid or not title:
            continue
        slug = (dossier.get("titreDossier") or {}).get("titreChemin") or uid
        url = f"https://www.assemblee-nationale.fr/dyn/{legislature}/dossiers/{slug}"
        record = LawRecord(
            f"an:{uid}", title, url, "assemblee", aliases={canonical_url(url)}
        )
        dates = []
        latest = None
        last_adoption_49 = None
        last_decision = None
        for act in walk(dossier.get("actesLegislatifs")):
            date = parse_date(act.get("dateActe"))
            if date:
                day = date.astimezone(PARIS).date()
                # Future discussions appear in the dossier before they take place.
                # Only the confirmed agenda may advertise an upcoming appointment.
                if day > today:
                    continue
                dates.append(date)
                stage = _stage(act)
                if stage == "assembly_decision":
                    last_decision = max(day, last_decision or day)
                if (stage == "assembly_decision"
                        and (act.get("statutConclusion") or {}).get("fam_code") == "TSORTF06"):
                    last_adoption_49 = max(day, last_adoption_49 or day)
                # Same-day acts follow parliamentary order within the dossier.
                if stage and (record.stage_date is None or day >= record.stage_date):
                    record.stage, record.stage_date, latest = stage, day, act
                    code = (act.get("codeActe") or "").split("-")[0]
                    if code.startswith("AN"):
                        record.reading_code = code
            if act.get("@xsi:type") == "Promulgation_Type" and date:
                record.status = "promulgated"
                # Publication is a French calendar date, not the preceding UTC day.
                record.published_at = parse_date(act["dateActe"][:10])
            if (
                act.get("@xsi:type") == "RetraitInitiative_Type"
                and record.status != "promulgated"
            ):
                record.status = "withdrawn"
            for vote_uid in as_list((act.get("voteRefs") or {}).get("voteRef")):
                if isinstance(vote_uid, str):
                    votes[vote_uid] = record.key
        # Some plenary decisions have no individual public ballot. Never
        # fabricate a scrutin ID, ballot date or breakdown for these decisions.
        if record.status == "pending" and record.stage == "assembly_decision":
            outcome = (latest.get("statutConclusion") or {}).get("fam_code")
            if outcome == "TSORTF06":
                record.status = "adopted"
                record.stage = "adoption_49_3"
            elif outcome in {"TSORTF01", "TSORTF02", "TSORTF03", "TSORTF18"}:
                record.status = "adopted"
            elif outcome == "TSORTF07":
                record.status = "rejected"
        if (last_adoption_49 and last_adoption_49 == last_decision
                and record.stage in {"constitutional_review", "constitutional_decision", "promulgated"}):
            record.historical_only = True
            if record.status == "pending":
                record.status = "adopted"
        record.activity_at = max(dates) if dates else None
        record.description = title_based_summary(record.official_title, record.status)
        record.description_source_url = record.source_url
        records[record.key] = record
    return records, votes


def apply_agenda(content: bytes, records: dict[str, LawRecord], today: date) -> None:
    """Match confirmed appointments by exact dossier ID, never by title."""
    events = {
        ("seance_type", "Vote solennel"): "vote",
        ("seance_type", "Discussion"): "plenary",
        ("seance_type", "Suite de la discussion"): "plenary",
        ("reunionCommission_type", "Examen"): "committee",
    }
    # Work on a separate index so a corrupt archive cannot leave half a schedule.
    upcoming = {}
    found = False
    for document in zip_documents(content, "json/reunion/"):
        meeting = document.get("reunion") or {}
        start = parse_date(meeting.get("timeStampDebut"))
        if not start:
            continue
        found = True
        day = start.astimezone(PARIS).date()
        if day < today or (meeting.get("cycleDeVie") or {}).get("etat") != "Confirmé":
            continue
        items = (meeting.get("ODJ") or {}).get("pointsODJ") or {}
        for item in as_list(items.get("pointODJ")):
            if (item.get("cycleDeVie") or {}).get("etat") != "Confirmé":
                continue
            event = events.get((meeting.get("@xsi:type"), item.get("typePointODJ")))
            if not event:
                continue
            refs = item.get("dossiersLegislatifsRefs") or {}
            for uid in as_list(refs.get("dossierRef")):
                key = f"an:{uid}"
                if key not in records or records[key].status != "pending":
                    continue
                # Prefer the nearest date, then an explicit vote on the same day.
                candidate = (day, event != "vote", start, event)
                if key not in upcoming or candidate < upcoming[key]:
                    upcoming[key] = candidate
    if not found:
        raise ValueError("Agenda sans réunion datée")
    for key, (day, _, _, event) in upcoming.items():
        records[key].scheduled_event = event
        records[key].scheduled_date = day


def parse_scrutins(
    content: bytes,
    records: dict[str, LawRecord],
    references: dict[str, str],
    legislature: int,
) -> None:
    # Exact normalized title is a conservative fallback for missing official refs.
    titles: dict[str, list[str]] = {}
    for key, record in records.items():
        titles.setdefault(normalized_subject(record.official_title), []).append(key)
    motions = {}
    seen = set()
    for document in zip_documents(content):
        scrutin = document.get("scrutin") or {}
        title = (scrutin.get("titre") or "").replace("’", "'")
        uid = scrutin.get("uid")
        day = parse_date(scrutin.get("dateScrutin"))
        if not uid or not day or uid in seen:
            continue
        seen.add(uid)
        if (scrutin.get("typeVote") or {}).get("codeTypeVote") == "MOC":
            subject = final_motion_subject(scrutin)
            if subject:
                motions.setdefault((subject, day.date()), []).append(
                    (scrutin.get("sort") or {}).get("code")
                )
            continue
        if not re.match(
            r"(?i)^\s*(?:sur )?l'ensemble (?:du projet|de la proposition) de loi\b", title
        ):
            continue
        dossier = (scrutin.get("objet") or {}).get("dossierLegislatif") or {}
        ref = dossier.get("dossierRef")
        key = references.get(uid)
        if key is None and ref:
            official = f"an:{ref}"
            if official in records:
                key = official
            elif re.fullmatch(r"DLR\d+L\d+N\d+", ref):
                # The ballot archive can arrive before its dossier.
                key = f"an-ref:{ref}"
        if key is None and not ref:
            candidates = titles.get(normalized_subject(title), [])
            if len(candidates) == 1:
                key = candidates[0]
        # Unlinked readings are grouped by exact subject, never by a few words.
        if key is None:
            import hashlib

            key = (
                f"an-subject:{legislature}:"
                + hashlib.sha256(normalized_subject(title).encode()).hexdigest()
            )
        if key not in records:
            records[key] = LawRecord(
                key,
                subject_title(title),
                f'https://www.assemblee-nationale.fr/dyn/{legislature}/scrutins/{scrutin.get("numero")}',
                "assemblee",
            )
        records[key].scrutins.append(scrutin)
    for (subject, day), results in motions.items():
        keys = titles.get(subject, [])
        if len(keys) == 1 and all(result == "rejeté" for result in results):
            record = records[keys[0]]
            if (record.status == "pending" and (record.stage_date is None or record.stage_date <= day)
                    and day <= datetime.now(PARIS).date()):
                record.confirmation_day = day
    for record in records.values():
        record.scrutins.sort(
            key=lambda s: (s["dateScrutin"], int(s.get("numero") or 0))
        )
        if record.scrutins:
            latest = record.scrutins[-1]
            record.vote_date = parse_date(latest["dateScrutin"])
            record.activity_at = max(
                filter(None, [record.activity_at, record.vote_date])
            )
            # A prior ballot is evidence for its own reading only.
            reading = reading_label(latest["titre"])
            newer_round = record.reading_code in {"ANNLEC", "ANLDEF", "AN2", "AN3"} and (
                reading in {"première lecture", "deuxième lecture", "nouvelle lecture"}
                and reading != {"ANNLEC": "nouvelle lecture", "AN2": "deuxième lecture"}.get(record.reading_code)
            )
            if record.historical_only or (record.stage_date and record.stage_date >= record.vote_date.date()
                    and (record.stage == "adoption_49_3" or
                         (record.stage == "assembly_decision" and record.stage_date > record.vote_date.date())
                         or (newer_round and record.status == "pending"))):
                record.vote_date = None
                record.historical_only = True
            elif record.status not in {"promulgated", "withdrawn"}:
                result = (latest.get("sort") or {}).get("code")
                record.status = {"adopté": "adopted", "rejeté": "rejected"}.get(
                    result, "unknown"
                )
        if record.description.startswith("Repère de lecture :"):
            record.description = title_based_summary(record.official_title, record.status)
            record.description_source_url = record.source_url


def signature_date(title: str) -> date | None:
    match = re.match(
        r"^(?:loi|ordonnance) (?:n[°º]\s*[\d-]+ )?du (\d{1,2}(?:er)? \w+ \d{4})", title, re.I
    )
    return french_date(match[1]) if match else None


def parse_rss(content: bytes) -> list[LawRecord]:
    root = ET.fromstring(content)
    dc = "{http://purl.org/dc/elements/1.1/}"
    records = []
    for item in root.findall(".//item"):
        title = plain_text(item.findtext("title"))
        link = item.findtext("link") or item.findtext("guid") or ""
        if not title or not link:
            continue
        url = canonical_url(link)
        identifier = item.findtext(dc + "identifier") or url
        kind = plain_text(item.findtext(dc + "type")).lower()
        status = (
            "promulgated"
            if re.match(r"(?i)^loi (?:du|n°)", title) or kind == "loi"
            else (
                "pending"
                if "projet de loi" in kind
                or "proposition de loi" in kind
                or re.match(r"(?i)^(?:projet|proposition) de loi", title)
                else "unknown"
            )
        )
        published = None
        if kind == "ordonnance" or re.match(r"^ordonnance\b", title, re.I):
            status = "ordinance"
        signed = signature_date(title)
        if status == "promulgated" and signed:
            published = parse_date(signed.isoformat())
        records.append(
            LawRecord(
                "vp:" + identifier,
                title,
                url,
                "vie_publique",
                status,
                plain_text(
                    item.findtext(dc + "description") or item.findtext("description")
                ),
                published_at=published,
                stage="ordinance" if status == "ordinance" else None,
                stage_date=signed if status == "ordinance" else None,
                activity_at=parse_date(item.findtext("pubDate")),
                aliases={url},
                description_source_url=url,
            )
        )
    if not records:
        raise ValueError("Flux RSS sans fiches législatives")
    return records


class OfficialLinks(HTMLParser):
    def __init__(self) -> None:
        super().__init__()
        self.links: set[str] = set()

    def handle_starttag(self, tag: str, attrs: list) -> None:
        if tag != "a":
            return
        url = dict(attrs).get("href", "")
        if re.match(
            r"^https?://(?:www\.)?assemblee-nationale\.fr/dyn/\d+/dossiers/", url
        ):
            self.links.add(canonical_url(url))


def merge_rss(
    records: dict[str, LawRecord], rss: list[LawRecord], links: dict[str, set[str]]
) -> None:
    by_url = {url: key for key, record in records.items() for url in record.aliases}
    by_title: dict[str, list[str]] = {}
    for key, record in records.items():
        by_title.setdefault(normalized_subject(record.official_title), []).append(key)
    for entry in rss:
        # An ordonnance is not its parliamentary ratification bill.
        if entry.status == "ordinance":
            records[entry.key] = entry
            continue
        candidates = {
            by_url[url] for url in links.get(entry.key, set()) if url in by_url
        }
        if not candidates:
            candidates = set(by_title.get(normalized_subject(entry.official_title), []))
        if len(candidates) == 1:
            target = records[next(iter(candidates))]
            if entry.description:
                target.description = entry.description
                target.description_source_url = entry.source_url
            target.aliases.add(entry.source_url)
            # Dossier events are authoritative for status and publication dates.
        else:
            records[entry.key] = entry


def category_for(title: str, description: str) -> str:
    text = normalized_subject(title + " " + description)
    themes = [
        ("Éducation", ("etudiant", "ecole", "enseignement", "education", "universite")),
        ("Santé", ("sante", "malade", "ivg", "fin de vie")),
        ("Écologie", ("climat", "environnement", "ecologie")),
        (
            "Numérique",
            ("numerique", "reseaux", "internet", "intelligence artificielle"),
        ),
        ("Logement", ("logement", "loyer")),
        ("Travail", ("emploi", "travail", "chomage")),
        ("Économie", ("finances", "budget", "fiscal", "securite sociale")),
        ("Intérieur", ("securite", "justice", "police")),
        ("Transports", ("transport", "permis")),
    ]
    for category, keywords in themes:
        if any(re.search(r"\b" + word + r"\b", text) for word in keywords):
            return category
    return "Législation"
