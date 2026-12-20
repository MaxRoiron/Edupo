import json
from typing import Literal
from sqlmodel import Session
from ...core import get_session
from ..law.refresh import overview
from ..legal import edition
from ..institution.catalog import CATALOG, Catalog
from fastapi.responses import FileResponse

from fastapi import APIRouter, Depends, HTTPException, Response

from . import services
from ..users import User, get_current_user
from .watch import read_watch

router = APIRouter(tags=["Catalogue"])


INVALID_EDITION = (ValueError, OSError, KeyError, TypeError, AttributeError)


@router.get("/catalog/parties")
def political_catalog():
    try:
        return Response(content=services.parties()[0], media_type="application/json")
    except INVALID_EDITION:
        raise HTTPException(503, "Catalogue des partis indisponible")


@router.get("/catalog/games")
def game_catalog():
    try:
        return Response(content=services.games(), media_type="application/json")
    except INVALID_EDITION:
        raise HTTPException(503, "Catalogue des jeux indisponible")


@router.get("/catalog/portraits/{filename}")
def portrait(filename: str, version: str):
    try:
        path = services.portrait(filename, version)
    except INVALID_EDITION:
        path = None
    if path is None:
        raise HTTPException(404, "Portrait indisponible")
    return FileResponse(path)


@router.get("/admin/political-watch", tags=["Admin"])
def political_watch(
    category: Literal["candidatures", "retraits", "alliances", "programmes"] | None = None,
    user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    if user.role != "admin":
        raise HTTPException(403, "Administration requise")
    try:
        review = read_watch()
    except (ValueError, OSError):
        raise HTTPException(503, "Veille temporairement indisponible")
    if category:
        review["items"] = [item for item in review["items"] if category in item["categories"]]
    revisions = {"CGU": edition.version}
    for name, read in {
        "Partis": lambda: json.loads(services.parties()[0])["revision"],
        "Jeux": lambda: json.loads(services.games())["revision"],
        "Institutions": lambda: Catalog.model_validate_json(CATALOG.read_bytes()).revision,
    }.items():
        try:
            revisions[name] = read()
        except INVALID_EDITION:
            revisions[name] = None
    return {**review, "status": "à vérifier", "laws": overview(session), "editions": revisions}
