from datetime import datetime

from pydantic import BaseModel, model_validator


class SavedLawUpdate(BaseModel):
    favorite: bool | None = None
    archived: bool | None = None

    @model_validator(mode="after")
    def require_one_choice(self):
        if self.favorite is None and self.archived is None:
            raise ValueError("Indiquez favori ou archivé")
        return self


class SavedLawState(BaseModel):
    law_id: int
    favorite: bool
    archived: bool


class SavedLawItem(SavedLawState):
    title: str
    short_title: str | None
    category: str | None
    status: str
    is_active: bool
    updated_at: datetime
