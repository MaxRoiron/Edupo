from typing import Literal

from fastapi import APIRouter, Depends, Query
from sqlmodel import Session

from ...core import get_session
from ..users import User, get_current_user
from .services import (
    clear_saved_state,
    read_saved_laws,
    read_saved_state,
    update_saved_state,
)
from .shemas import SavedLawItem, SavedLawState, SavedLawUpdate


router = APIRouter(tags=["Saved Laws"])


@router.get("/me/saved-laws", response_model=list[SavedLawItem])
def my_saved_laws(
    offset: int = Query(0, ge=0), limit: int = Query(50, ge=1, le=100),
    collection: Literal["all", "favorites", "archives"] = "all",
    session: Session = Depends(get_session),
    user: User = Depends(get_current_user),
):
    return read_saved_laws(session, user.id, collection, offset, limit)


@router.get("/law/{law_id}/saved-state", response_model=SavedLawState)
def saved_state(
    law_id: int,
    session: Session = Depends(get_session),
    user: User = Depends(get_current_user),
):
    return read_saved_state(session, user.id, law_id)


@router.patch("/law/{law_id}/saved-state", response_model=SavedLawState)
def save_law_state(
    law_id: int,
    choice: SavedLawUpdate,
    session: Session = Depends(get_session),
    user: User = Depends(get_current_user),
):
    return update_saved_state(session, user.id, law_id, choice)


@router.delete("/law/{law_id}/saved-state", response_model=SavedLawState)
def delete_saved_state(
    law_id: int,
    session: Session = Depends(get_session),
    user: User = Depends(get_current_user),
):
    return clear_saved_state(session, user.id, law_id)
