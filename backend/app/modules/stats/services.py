from sqlalchemy import case, func
from sqlmodel import Session, select
from ...core import settings
from ..political_party.model import PoliticalParty, PartyVote
from ..user_vote.model import UserVote
from .schemas import PartyMatchResult


def calculate_user_party_matching(session: Session, user_id: int) -> list[PartyMatchResult]:
    # Ignore contradictory positions instead of letting duplicate records skew a score.
    positions = (
        select(PartyVote.party_id, PartyVote.law_id, func.min(PartyVote.position_id).label("position"))
        .group_by(PartyVote.party_id, PartyVote.law_id)
        .having(func.count(func.distinct(PartyVote.position_id)) == 1).subquery()
    )
    common = func.count()
    matches = func.sum(case((positions.c.position == UserVote.position_id, 1), else_=0))
    rows = session.exec(
        select(PoliticalParty, common, matches)
        .join(positions, positions.c.party_id == PoliticalParty.id)
        .join(UserVote, UserVote.law_id == positions.c.law_id)
        .where(UserVote.user_id == user_id)
        .group_by(PoliticalParty.id)
        .having(common >= settings.MATCH_MIN_VOTES)
    )
    results = [
        PartyMatchResult(party_id=p.id, party_name=p.name, party_abbreviation=p.abbreviation,
                         match_percentage=round(100 * score / count, 2), common_votes_count=count)
        for p, count, score in rows
    ]
    return sorted(results, key=lambda result: (-result.match_percentage, result.party_id))


def law_totals(session: Session) -> dict:
    from ..law.model import Law

    rows = session.exec(select(Law.status, func.count(Law.id))
                        .where(Law.is_active, ~Law.hidden_by_admin)
                        .group_by(Law.status)).all()
    counts = dict(rows)
    return {"total": sum(counts.values()), "by_status": counts}


def law_statistics(session: Session, law_id: int) -> dict:
    from fastapi import HTTPException
    from ..law.services import read_law, public_laws

    law = read_law(session, law_id)
    if not law.is_active or law.hidden_by_admin:
        raise HTTPException(404, "Loi indisponible")
    view = public_laws(session, [law])[0]
    return {"law_id": view.id, "status": view.status, "stage": view.stage,
            "scrutin_id": view.scrutin_id, "reading_count": len(view.readings),
            "readings": view.readings}
