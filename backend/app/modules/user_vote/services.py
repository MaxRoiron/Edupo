from sqlmodel import Session, select
from datetime import UTC, datetime
from sqlalchemy import and_, or_, func, exists
from sqlalchemy.orm import load_only

from ..law.model import Law, LawScrutin, Vote
from .model import UserVote


def _ballot_for_law():
    # Imported dossiers have an explicit current ballot, or historical ballots only.
    return and_(
        LawScrutin.law_id == Law.id,
        Law.stage.is_distinct_from("adoption_49_3"),
        or_(LawScrutin.uid == Law.scrutin_id,
            and_(Law.scrutin_id.is_(None), Law.source != "assemblee")),
    )


def _filters(user_id: int, since: datetime | None, until: datetime | None):
    conditions = [UserVote.user_id == user_id]
    if since is not None:
        conditions.append(UserVote.voted_at >= since)
    if until is not None:
        conditions.append(UserVote.voted_at < until)
    return conditions


def vote_counts(session: Session, user_id: int, since=None, until=None) -> dict:
    """Aggregate the account's full selection independently of page size."""
    current = exists(select(LawScrutin.id).where(_ballot_for_law())).correlate(Law)
    total, results = session.exec(
        select(func.count(UserVote.id), func.count(UserVote.id).filter(current))
        .select_from(UserVote).join(Law, UserVote.law_id == Law.id)
        .where(*_filters(user_id, since, until))
    ).one()
    undated = session.exec(select(UserVote.id).where(
        UserVote.user_id == user_id, UserVote.voted_at.is_(None)
    ).limit(1)).first() is not None
    return {"total": total, "with_results": results, "has_undated": undated}


def read_my_votes(session: Session, user_id: int, offset: int = 0, limit: int = 50,
                  since: datetime | None = None, until: datetime | None = None) -> list[dict]:
    """Read only this user's saved choices and locally stored official outcomes."""
    rows = session.exec(
        select(UserVote, Law, Vote)
        .join(Law, UserVote.law_id == Law.id)
        .join(Vote, UserVote.position_id == Vote.id)
        .where(*_filters(user_id, since, until))
        .options(load_only(Law.id, Law.title, Law.short_title, Law.category, Law.status,
                           Law.activity_at, Law.is_active))
        .order_by(UserVote.voted_at.desc().nullslast(), UserVote.id.desc())
        .offset(offset).limit(limit)
    ).all()
    if not rows:
        return []

    law_ids = [law.id for _, law, _ in rows]
    payload = LawScrutin.payload
    scrutins = session.exec(
        select(LawScrutin.law_id, payload["syntheseVote"], payload["sort"], payload["dateScrutin"])
        .join(Law, _ballot_for_law())
        .where(LawScrutin.law_id.in_(law_ids))
        .distinct(LawScrutin.law_id)
        .order_by(LawScrutin.law_id, LawScrutin.vote_date.desc(), LawScrutin.id.desc())
    )
    latest_scrutin = {law_id: (summary, result, date) for law_id, summary, result, date in scrutins}

    result = []
    for user_vote, law, vote in rows:
        scrutin = latest_scrutin.get(law.id)
        assembly = None
        if scrutin is not None:
            synthesis = scrutin[0] or {}
            decompte = synthesis.get("decompte") or {}
            counts = {
                key: int(decompte.get(key) or 0)
                for key in ("pour", "contre", "abstentions")
            }
            assembly = {
                **counts,
                "votants": int(synthesis.get("nombreVotants") or sum(counts.values())),
                "sort": (scrutin[1] or {}).get("code") or "",
                "vote_date": scrutin[2],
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
