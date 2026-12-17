from fastapi import APIRouter, Depends
from sqlmodel import Session

from ...core import get_session
from ..users import User, get_current_user
from .services import read_my_votes
from .shemas import MyVoteItem


router = APIRouter()


@router.get("/me/votes", response_model=list[MyVoteItem], tags=["User Vote"])
def my_votes(
    session: Session = Depends(get_session),
    user: User = Depends(get_current_user),
):
    return read_my_votes(session, user.id)
