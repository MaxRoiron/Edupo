from typing import Literal

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, StrictBool
from sqlalchemy import delete
from sqlmodel import Session, select

from ..core import get_session, settings
from .consents import ConsentEvent, VERSION, allowed, lock_account, record, require_choice
from .law.model import Vote, Law
from .user_data.model import UserData
from .user_saved_law.model import UserSavedLaw
from .user_vote.model import UserVote
from .users import User, get_current_user

router = APIRouter(prefix="/me", tags=["Confidentialité"])


class Choice(BaseModel):
    granted: StrictBool
    version: str


@router.get("/consents")
def choices(user: User = Depends(get_current_user), session: Session = Depends(get_session)):
    return {
        "version": VERSION,
        "terms": allowed(session, user.id, "terms"),
        "opinions": allowed(session, user.id, "opinions"),
        "matching": allowed(session, user.id, "matching"),
        "matching_available": settings.MATCHING_ENABLED,
        "minimum_votes": settings.MATCH_MIN_VOTES,
        "has_votes": session.exec(select(UserVote.id).where(UserVote.user_id == user.id).limit(1)).first() is not None,
    }


@router.put("/consents/{purpose}")
def set_choice(purpose: Literal["opinions", "matching"], choice: Choice,
               user: User = Depends(get_current_user), session: Session = Depends(get_session)):
    lock_account(session, user.id)
    if choice.granted and choice.version != VERSION:
        raise HTTPException(409, "consent_version_changed")
    if purpose == "matching" and choice.granted:
        if not settings.MATCHING_ENABLED:
            raise HTTPException(403, "matching_disabled")
        require_choice(session, user.id, "opinions")
    if purpose == "opinions" and not choice.granted:
        session.execute(delete(UserVote).where(UserVote.user_id == user.id))
        record(session, user.id, "matching", False)
    record(session, user.id, purpose, choice.granted)
    session.commit()
    return choices(user, session)


@router.get("/export")
def export_account(user: User = Depends(get_current_user), session: Session = Depends(get_session)):
    profile = session.exec(select(UserData).where(UserData.user_id == user.id)).first()
    votes = session.exec(
        select(UserVote, Vote.position, Law.title)
        .join(Vote, Vote.id == UserVote.position_id).join(Law, Law.id == UserVote.law_id)
        .where(UserVote.user_id == user.id)
    )
    saved = session.exec(
        select(UserSavedLaw, Law.title).join(Law, Law.id == UserSavedLaw.law_id)
        .where(UserSavedLaw.user_id == user.id)
    )
    return {
        "account": user.model_dump(include={"id", "username", "email", "created_at", "role", "ggid"}),
        "profile": profile,
        "votes": [{"law_id": v.law_id, "title": title, "position": pos, "voted_at": v.voted_at}
                  for v, pos, title in votes],
        "saved_laws": [dict(row.model_dump(), title=title) for row, title in saved],
        "consents": session.exec(select(ConsentEvent).where(ConsentEvent.user_id == user.id)
                                 .order_by(ConsentEvent.id)).all(),
    }
