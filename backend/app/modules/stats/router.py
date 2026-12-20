from fastapi import APIRouter, Depends, HTTPException
from ...core import settings
from ..consents import lock_account, require_choice
from sqlmodel import Session
from ...core import get_session
from ..users import User, get_current_user
from .schemas import PartyMatchResult
from .services import calculate_user_party_matching, law_totals, law_statistics

router = APIRouter()

# ============================================================================
# USER STATS
# ============================================================================

@router.get("/me/stats/match", response_model=list[PartyMatchResult], tags=["User"])
def get_my_party_matches(session: Session = Depends(get_session), user: User = Depends(get_current_user)):
    """
    Returns the percentage of matching votes between the current user and each political party.
    Only considers laws where both the user and the party have voted.
    """
    if not settings.MATCHING_ENABLED:
        raise HTTPException(403, "matching_disabled")
    lock_account(session, user.id)
    require_choice(session, user.id, "opinions")
    require_choice(session, user.id, "matching")
    return calculate_user_party_matching(session, user.id)

# ============================================================================
# GLOBAL STATS
# ============================================================================

@router.get("/stats/laws", tags=["Stats"])
def get_all_laws_stats(session: Session = Depends(get_session), user: User = Depends(get_current_user)):
    """Public dossier counts only. Private opinions never enter these totals."""
    return law_totals(session)


@router.get("/stats/laws/{law_id}", tags=["Stats"])
def get_law_stats(law_id: int, session: Session = Depends(get_session), user: User = Depends(get_current_user)):
    return law_statistics(session, law_id)
