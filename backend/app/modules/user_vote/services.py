from sqlmodel import Session, select
from datetime import UTC

from ..law.model import Law, LawScrutin, Vote
from .model import UserVote


def read_my_votes(session: Session, user_id: int) -> list[dict]:
    """Read only this user's saved choices and locally stored official outcomes."""
    rows = session.exec(
        select(UserVote, Law, Vote)
        .join(Law, UserVote.law_id == Law.id)
        .join(Vote, UserVote.position_id == Vote.id)
        .where(UserVote.user_id == user_id)
        .order_by(UserVote.voted_at.desc(), UserVote.id.desc())
    ).all()
    if not rows:
        return []

    law_ids = [law.id for _, law, _ in rows]
    scrutins = session.exec(
        select(LawScrutin)
        .where(LawScrutin.law_id.in_(law_ids))
        .order_by(LawScrutin.vote_date.desc(), LawScrutin.id.desc())
    ).all()
    latest_scrutin = {}
    for scrutin in scrutins:
        latest_scrutin.setdefault(scrutin.law_id, scrutin)

    result = []
    for user_vote, law, vote in rows:
        scrutin = latest_scrutin.get(law.id)
        assembly = None
        if scrutin is not None:
            synthesis = scrutin.payload.get("syntheseVote") or {}
            decompte = synthesis.get("decompte") or {}
            counts = {
                key: int(decompte.get(key) or 0)
                for key in ("pour", "contre", "abstentions")
            }
            assembly = {
                **counts,
                "votants": int(synthesis.get("nombreVotants") or sum(counts.values())),
                "sort": (scrutin.payload.get("sort") or {}).get("code") or "",
                "vote_date": scrutin.payload.get("dateScrutin"),
            }
        result.append(
            {
                "law_id": law.id,
                "title": law.title,
                "short_title": law.short_title,
                "category": law.category,
                "status": law.status,
                "activity_at": law.activity_at,
                "is_active": law.is_active,
                "position": vote.position,
                "voted_at": (
                    user_vote.voted_at.replace(tzinfo=UTC)
                    if user_vote.voted_at is not None
                    and user_vote.voted_at.tzinfo is None
                    else user_vote.voted_at
                ),
                "assembly": assembly,
            }
        )
    return result
