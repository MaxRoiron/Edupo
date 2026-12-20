"""Versioned choices. The row lock serializes a withdrawal with a concurrent vote."""
from datetime import datetime, timezone
from typing import Literal

from fastapi import HTTPException
from sqlalchemy import Column, DateTime, Index
from sqlmodel import Field, Session, SQLModel, select

from .legal import edition

VERSION = edition.version
Purpose = Literal["terms", "opinions", "matching"]


class ConsentEvent(SQLModel, table=True):
    __table_args__ = (Index("ix_consent_history", "user_id", "purpose", "id"),)
    id: int | None = Field(default=None, primary_key=True)
    user_id: int = Field(foreign_key="user.id", ondelete="CASCADE")
    purpose: str
    version: str
    granted: bool
    recorded_at: datetime = Field(
        default_factory=lambda: datetime.now(timezone.utc),
        sa_column=Column(DateTime(timezone=True), nullable=False),
    )


def lock_account(session: Session, user_id: int):
    from .users.model import User

    if session.exec(select(User.id).where(User.id == user_id).with_for_update()).first() is None:
        raise HTTPException(401, "Compte indisponible")


def allowed(session: Session, user_id: int, purpose: Purpose) -> bool:
    event = session.exec(
        select(ConsentEvent)
        .where(ConsentEvent.user_id == user_id, ConsentEvent.purpose == purpose)
        .order_by(ConsentEvent.id.desc()).limit(1)
    ).first()
    return bool(event and event.granted and event.version == VERSION)


def require_choice(session: Session, user_id: int, purpose: Purpose):
    if not allowed(session, user_id, purpose):
        raise HTTPException(403, f"{purpose}_consent_required")


def record(session: Session, user_id: int, purpose: Purpose, granted: bool):
    session.add(ConsentEvent(user_id=user_id, purpose=purpose, granted=granted, version=VERSION))
