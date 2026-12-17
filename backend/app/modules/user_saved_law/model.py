from datetime import UTC, datetime

from sqlalchemy import UniqueConstraint
from sqlmodel import Field, SQLModel


class UserSavedLaw(SQLModel, table=True):
    __table_args__ = (
        UniqueConstraint("user_id", "law_id", name="uq_usersavedlaw_user_law"),
    )

    id: int | None = Field(default=None, primary_key=True)
    user_id: int = Field(index=True, foreign_key="user.id", ondelete="CASCADE")
    law_id: int = Field(index=True, foreign_key="law.id", ondelete="CASCADE")
    favorite: bool = Field(default=False, nullable=False)
    archived: bool = Field(default=False, nullable=False)
    updated_at: datetime = Field(default_factory=lambda: datetime.now(UTC))
