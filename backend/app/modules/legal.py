"""Pin the text and consent version together for the lifetime of each API process."""
from datetime import date
from pathlib import Path
from typing import Literal

from fastapi import APIRouter
from pydantic import BaseModel, Field, field_validator


class LegalEdition(BaseModel):
    schemaVersion: Literal[1]
    version: str = Field(pattern=r"^\d{4}-\d{2}-\d{2}$")
    notice: str = Field(min_length=1)
    sections: dict[str, str]

    @field_validator("version")
    @classmethod
    def valid_date(cls, value):
        date.fromisoformat(value)
        return value

    @field_validator("sections")
    @classmethod
    def complete(cls, sections):
        required = {"Conditions générales d’utilisation", "Opinions politiques", "Proximité avec les partis"}
        if not required <= sections.keys() or any(not text.strip() for text in sections.values()):
            raise ValueError("Édition incomplète")
        return sections


edition = LegalEdition.model_validate_json(
    (Path(__file__).resolve().parents[2] / "catalog/legal.json").read_bytes()
)
router = APIRouter(tags=["Confidentialité"])


@router.get("/catalog/legal")
def legal_catalog() -> LegalEdition:
    return edition
