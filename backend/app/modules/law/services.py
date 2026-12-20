from sqlmodel import Session, select
from sqlalchemy import case, or_, func, text
from .text import clean_law_title, subject_title, relevance_score
from datetime import datetime, timezone
from fastapi import HTTPException, status
from .model import Law, Vote
from .sources import PARIS
from .shemas import LawView, LawCreate, LawUpdate, VoteCreate, Voteview, VoteUpdate


def public_laws(session: Session, laws) -> list[LawView]:
    """Read ballot metadata in one query without fetching nominal vote lists."""
    from .decisions import reading_label
    from .model import LawScrutin
    from .shemas import ReadingView

    views = {law.id: LawView.model_validate(law, from_attributes=True) for law in laws}
    if not views:
        return []
    payload = LawScrutin.payload
    rows = session.exec(
        select(LawScrutin.law_id, LawScrutin.uid, LawScrutin.vote_date,
               LawScrutin.source_url, payload["titre"].as_string(),
               payload["sort"]["code"].as_string())
        .where(LawScrutin.law_id.in_(list(views)))
        .order_by(LawScrutin.vote_date.desc(), payload["numero"].as_integer().desc())
    )
    for law_id, uid, day, url, title, result in rows:
        views[law_id].readings.append(ReadingView(
            scrutin_id=uid, date=day.date(), label=reading_label(title or ""),
            result=result, source_url=url,
        ))
    return list(views.values())


def read_all_law(
    session: Session,
    group: str | None = None,
    query: str = "",
    limit: int = 50,
    offset: int = 0,
):
    statement = select(Law).where(Law.is_active == True)
    if group == "pending":
        # Show the nearest confirmed appointments first. Expired appointments
        # must not keep a text pinned if the next import is delayed.
        upcoming = case(
            (Law.scheduled_date >= datetime.now(PARIS).date(), Law.scheduled_date)
        )
        statement = statement.where(Law.status == "pending").order_by(
            upcoming.asc().nulls_last()
        )
    elif group == "ordinances":
        statement = statement.where(Law.status == "ordinance")
    elif group == "voted":
        statement = statement.where(
            Law.status.in_(["adopted", "rejected", "promulgated"])
        )
    if query.strip():
        if session.get_bind().dialect.name == "postgresql":
            statement = statement.where(
                text(
                    "to_tsvector('french', coalesce(title, '') || ' ' || coalesce(description, '')) @@ plainto_tsquery('french', :law_search)"
                ).bindparams(law_search=query.strip())
            )
        else:
            escaped = (
                query.strip()
                .replace("\\", "\\\\")
                .replace("%", "\\%")
                .replace("_", "\\_")
            )
            pattern = f"%{escaped}%"
            statement = statement.where(
                or_(
                    Law.title.ilike(pattern, escape="\\"),
                    Law.description.ilike(pattern, escape="\\"),
                )
            )
    statement = statement.order_by(
        func.coalesce(
            Law.activity_at, Law.vote_date, Law.published_at, Law.updated_at
        ).desc(),
        Law.relevance.desc(),
        Law.id.desc(),
    )
    return session.exec(statement.offset(offset).limit(limit)).all()


def read_law(session: Session, id_law: int):
    seen = set()
    while id_law not in seen:
        seen.add(id_law)
        law = session.get(Law, id_law)
        if law is None:
            raise HTTPException(status_code=404, detail="Loi indisponible")
        if law.merged_into_id is None:
            return law
        id_law = law.merged_into_id
    raise HTTPException(status_code=409, detail="Références de dossier incohérentes")


def add_law(session: Session, law: LawCreate):
    db_law = Law.model_validate(law)
    db_law.hidden_by_admin = not law.is_active
    db_law.official_title = law.title
    db_law.short_title = subject_title(law.title)
    db_law.title = clean_law_title(law.title)
    db_law.relevance = relevance_score(law.title, law.description)
    session.add(db_law)
    session.commit()
    session.refresh(db_law)
    return db_law


def update_law(session: Session, id_law: int, law: LawUpdate):
    db_law = session.exec(select(Law).where(Law.id == id_law)).first()
    if not db_law:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Law not found"
        )
    law_data = law.model_dump(exclude_unset=True)
    for key, value in law_data.items():
        setattr(db_law, key, value)
    if "is_active" in law_data:
        db_law.hidden_by_admin = not law_data["is_active"]
    if "title" in law_data:
        db_law.official_title = law_data["title"]
        db_law.short_title = subject_title(law_data["title"])
        db_law.title = clean_law_title(law_data["title"])
    db_law.updated_at = datetime.now(timezone.utc)
    db_law.relevance = relevance_score(
        db_law.official_title or db_law.title, db_law.description
    )
    session.add(db_law)
    session.commit()
    session.refresh(db_law)
    return db_law


def delete_law(session: Session, id_law: int):
    db_law = session.exec(select(Law).where(Law.id == id_law)).first()
    if not db_law:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Law not found"
        )
    db_law.is_active = False
    db_law.hidden_by_admin = True
    session.add(db_law)
    session.commit()
    return {"message": "Law deleted successfully"}


def read_all_vote(session: Session):
    return session.exec(select(Vote)).all()


def read_vote(session: Session, id_vote: int):
    vote = session.exec(select(Vote).where(Vote.id == id_vote)).first()
    if not vote:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="vote not found"
        )
    return vote


def add_vote(session: Session, vote: VoteCreate):
    db_vote = Vote.model_validate(vote)
    session.add(db_vote)
    session.commit()
    session.refresh(db_vote)
    return db_vote


def update_vote(session: Session, id_vote: int, vote: VoteUpdate):
    db_vote = session.exec(select(Vote).where(Vote.id == id_vote)).first()
    if not db_vote:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="vote not found"
        )
    vote_data = vote.model_dump(exclude_unset=True)
    for key, value in vote_data.items():
        setattr(db_vote, key, value)
    session.add(db_vote)
    session.commit()
    session.refresh(db_vote)
    return db_vote


def delete_vote(session: Session, id_vote: int):
    db_vote = session.exec(select(Vote).where(Vote.id == id_vote)).first()
    if not db_vote:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="vote not found"
        )
    session.delete(db_vote)
    session.commit()
    return {"message": "vote deleted successfully"}


def read_citizen_vote(session: Session, law_id: int, user_id: int) -> dict:
    from app.modules.user_vote.model import UserVote

    law_id = read_law(session, law_id).id
    position = session.exec(
        select(Vote.position)
        .join(UserVote, UserVote.position_id == Vote.id)
        .where(UserVote.user_id == user_id, UserVote.law_id == law_id)
    ).first()
    return {"law_id": law_id, "position": position}


def save_citizen_vote(
    session: Session, law_id: int, user_id: int, position: str
) -> dict:
    from app.modules.user_vote.model import UserVote
    from sqlalchemy.dialects.postgresql import insert as pg_insert
    from sqlalchemy.dialects.sqlite import insert as sqlite_insert
    from datetime import UTC, datetime

    law = read_law(session, law_id)
    law_id = law.id
    if not law.is_active or law.status != "pending":
        raise HTTPException(
            status_code=409, detail="Le vote citoyen est fermé pour ce texte"
        )
    insert = (
        pg_insert if session.get_bind().dialect.name == "postgresql" else sqlite_insert
    )
    session.execute(
        insert(Vote)
        .values(position=position)
        .on_conflict_do_nothing(index_elements=["position"])
    )
    vote = session.exec(select(Vote).where(Vote.position == position)).one()
    voted_at = datetime.now(UTC)
    statement = insert(UserVote).values(
        user_id=user_id, law_id=law_id, position_id=vote.id, voted_at=voted_at
    )
    session.execute(
        statement.on_conflict_do_update(
            index_elements=["user_id", "law_id"],
            set_={"position_id": vote.id, "voted_at": voted_at},
        )
    )
    session.commit()
    return {"law_id": law_id, "position": position}
