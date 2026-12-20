from datetime import UTC, datetime

from fastapi import HTTPException
from sqlalchemy.dialects.postgresql import insert as pg_insert
from sqlalchemy.dialects.sqlite import insert as sqlite_insert
from sqlmodel import Session, select

from ..law.model import Law
from ..law.services import read_law
from .model import UserSavedLaw
from .shemas import SavedLawUpdate


def read_saved_laws(session: Session, user_id: int, collection: str, offset: int = 0, limit: int = 50) -> list[dict]:
    query = (
        select(UserSavedLaw, Law)
        .join(Law, UserSavedLaw.law_id == Law.id)
        .where(
            UserSavedLaw.user_id == user_id,
            Law.hidden_by_admin == False,  # noqa: E712
        )
        .order_by(UserSavedLaw.updated_at.desc(), UserSavedLaw.id.desc())
    )
    if collection == "favorites":
        query = query.where(UserSavedLaw.favorite == True)  # noqa: E712
    elif collection == "archives":
        query = query.where(UserSavedLaw.archived == True)  # noqa: E712
    else:
        query = query.where(
            (UserSavedLaw.favorite == True) | (UserSavedLaw.archived == True)  # noqa: E712
        )
    return [
        {
            "law_id": law.id,
            "title": law.title,
            "short_title": law.short_title,
            "category": law.category,
            "status": law.status,
            "is_active": law.is_active,
            "favorite": saved.favorite,
            "archived": saved.archived,
            "updated_at": saved.updated_at,
        }
        for saved, law in session.exec(query.offset(offset).limit(limit)).all()
    ]


def read_saved_state(session: Session, user_id: int, law_id: int) -> dict:
    law_id = read_law(session, law_id).id
    saved = session.exec(
        select(UserSavedLaw).where(
            UserSavedLaw.user_id == user_id, UserSavedLaw.law_id == law_id
        )
    ).first()
    return {
        "law_id": law_id,
        "favorite": saved.favorite if saved else False,
        "archived": saved.archived if saved else False,
    }


def update_saved_state(
    session: Session, user_id: int, law_id: int, choice: SavedLawUpdate
) -> dict:
    law = read_law(session, law_id)
    law_id = law.id
    if not law.is_active or law.hidden_by_admin:
        if choice.favorite is True or choice.archived is True:
            raise HTTPException(status_code=404, detail="Loi indisponible")
        saved = session.exec(
            select(UserSavedLaw).where(
                UserSavedLaw.user_id == user_id, UserSavedLaw.law_id == law_id
            )
        ).first()
        if saved is None:
            return {"law_id": law_id, "favorite": False, "archived": False}
    insert = (
        pg_insert if session.get_bind().dialect.name == "postgresql" else sqlite_insert
    )
    values = {
        "user_id": user_id,
        "law_id": law_id,
        "favorite": choice.favorite if choice.favorite is not None else False,
        "archived": choice.archived if choice.archived is not None else False,
        "updated_at": datetime.now(UTC),
    }
    updates = {"updated_at": values["updated_at"]}
    if choice.favorite is not None:
        updates["favorite"] = choice.favorite
    if choice.archived is not None:
        updates["archived"] = choice.archived
    session.execute(
        insert(UserSavedLaw)
        .values(**values)
        .on_conflict_do_update(index_elements=["user_id", "law_id"], set_=updates)
    )
    session.commit()
    return read_saved_state(session, user_id, law_id)


def clear_saved_state(session: Session, user_id: int, law_id: int) -> dict:
    law_id = read_law(session, law_id).id
    saved = session.exec(
        select(UserSavedLaw).where(
            UserSavedLaw.user_id == user_id, UserSavedLaw.law_id == law_id
        )
    ).first()
    if saved:
        session.delete(saved)
        session.commit()
    return {"law_id": law_id, "favorite": False, "archived": False}
