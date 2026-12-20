from datetime import UTC
from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import AwareDatetime
from sqlmodel import Session

from ...core import get_session
from ..users import User, get_current_user
from .services import read_my_votes, vote_counts
from .shemas import MyVoteItem, VotePage

router = APIRouter()


@router.get("/me/votes", response_model=VotePage | list[MyVoteItem], tags=["User Vote"])
def my_votes(
    offset: int = Query(0, ge=0), limit: int = Query(50, ge=1, le=100),
    since: AwareDatetime | None = None, until: AwareDatetime | None = None,
    overview: bool = False,
    session: Session = Depends(get_session),
    user: User = Depends(get_current_user),
):
    if since and until and since >= until:
        raise HTTPException(422, "Période invalide")
    # Database timestamps are UTC without timezone. The upper bound is exclusive.
    start = since.astimezone(UTC).replace(tzinfo=None) if since else None
    end = until.astimezone(UTC).replace(tzinfo=None) if until else None
    items = read_my_votes(session, user.id, offset, limit, start, end)
    if not overview:
        return items
    return {"items": items, **vote_counts(session, user.id, start, end)}
