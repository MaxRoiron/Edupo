"""Public editions. Validate once per atomic replacement, without database work."""
from datetime import date
from functools import lru_cache
import hashlib
import json
from pathlib import Path
import re

from ..institution.catalog import https
from ...core import settings

CATALOG_DIR = Path(__file__).resolve().parents[3] / "catalog"


def _check(condition, message: str):
    if not condition:
        raise ValueError(message)


def _ids(rows):
    values = {row["id"] for row in rows}
    _check(values and len(values) == len(rows) and all(values), "Identifiants manquants ou dupliqués")
    return values


def _edition(data):
    _check(data["schemaVersion"] == 1 and type(data["revision"]) is int
           and data["revision"] > 0, "Version invalide")


def validate_parties(data: dict) -> dict:
    _edition(data)
    date.fromisoformat(data["checkedAt"])
    _ids(data["parties"])
    portraits = {}
    for party in data["parties"]:
        identity = party["identity"]
        _check(identity["position"] and re.fullmatch("#[0-9A-Fa-f]{6}", identity["color"]),
               "Identité incomplète")
        campaign = party["election2027"]
        if campaign["status"] == "withdrawn":
            _check(campaign["withdrawal"]["outcome"], "Retrait sans explication")
        sources = _ids(party["sources"])
        people = party["leadership"] + campaign["people"]
        _check(people, "Représentant absent")
        for entry in [campaign, *people, *party["proposals"]]:
            _check(entry["sourceIds"] and set(entry["sourceIds"]) <= sources, "Source inconnue")
        for source in party["sources"]:
            https(source["url"])
        for person in people:
            _portrait(person, portraits)
    for candidate in data["additionalCandidates"]:
        _portrait(candidate, portraits)
    return portraits


def _portrait(person, portraits):
    info = person["portrait"]
    _check(person["personId"] and info["author"] and info["license"], "Crédit manquant")
    https(info["sourceUrl"])
    if info["licenseUrl"]:
        https(info["licenseUrl"])
    filename = info["file"]
    _check(re.fullmatch(r"[A-Za-z0-9_-]+\.(jpg|webp|png|jpeg)", filename)
           and re.fullmatch("[a-f0-9]{16}", info["version"]), "Portrait invalide")
    _check(portraits.setdefault(filename, info) == info, "Crédits contradictoires")


def validate_games(data: dict, party_ids: set):
    _edition(data)
    modes = {"structure_politique": _ids(data["topics"]), "partis_politiques": party_ids}
    games = [game for pack in data["packs"].values() for game in pack]
    _ids(games)
    for game in games:
        _check(game["tags"] and set(game["tags"]) <= modes[game["mode"]], "Thème inconnu")
        body = game["data"]
        if game["type"] == "quiz":
            _check(body["prompt"] and 2 <= len(body["choices"]) <= 4
                   and body["correct"] in body["choices"], "Quiz invalide")
        elif game["type"] == "timeline":
            _check(body["title"] and len(_ids(body["items"])) >= 2, "Chronologie invalide")
        elif game["type"] == "groups":
            _check(len(_ids(body["groups"])) >= 2, "Groupes invalides")
            _ids([item for group in body["groups"] for item in group["items"]])
        else:
            raise ValueError("Type de jeu inconnu")


def _stamp(path: Path):
    stat = path.stat()
    return path, stat.st_ino, stat.st_mtime_ns, stat.st_size


@lru_cache(maxsize=2)
def _parties(stamp):
    content = stamp[0].read_bytes()
    data = json.loads(content)
    return content, validate_parties(data), frozenset(_ids(data["parties"]))


def parties():
    return _parties(_stamp(Path(settings.POLITICAL_CATALOG_PATH)))


@lru_cache(maxsize=2)
def _games(stamp, party_ids):
    content = stamp[0].read_bytes()
    validate_games(json.loads(content), party_ids)
    return content


def games():
    return _games(_stamp(CATALOG_DIR / "games.json"), parties()[2])


def portrait(filename: str, version: str) -> Path | None:
    media = parties()[1].get(filename)
    if not media or version != media["version"] or "à vérifier" in media["license"]:
        return None
    path = CATALOG_DIR / "portraits" / filename
    if hashlib.sha256(path.read_bytes()).hexdigest()[:16] != version:
        return None
    return path
