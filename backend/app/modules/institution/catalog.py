"""Versioned editorial data. The maps themselves stay bundled in Flutter."""
from datetime import date
from pathlib import Path
from typing import Annotated, Literal
from urllib.parse import urlsplit

from pydantic import BaseModel, ConfigDict, Field, AfterValidator, model_validator

CATALOG = Path(__file__).resolve().parents[3] / "catalog" / "institutions.json"
AREAS = {
    "fr": "01 02 03 04 06 11 24 27 28 32 44 52 53 75 76 84 93 94",
    "us": "AL AK AZ AR CA CO CT DE FL GA HI ID IL IN IA KS KY LA ME MD MA MI MN MS MO MT NE NV NH NJ NM NY NC ND OH OK OR PA RI SC SD TN TX UT VT VA WA WV WI WY",
}


def https(url: str) -> str:
    parts = urlsplit(url)
    if parts.scheme != "https" or not parts.hostname or parts.username is not None:
        raise ValueError("Source HTTPS requise")
    return url


Link = Annotated[str, AfterValidator(https)]


class Entry(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True, str_min_length=1)


class Level(Entry):
    title: str
    subtitle: str
    example: str


class Institution(Entry):
    name: str
    role: str
    detail: str
    power: str
    example: str


class Step(Entry):
    title: str
    summary: str
    detail: str


class Term(Entry):
    word: str
    definition: str


class Source(Entry):
    label: str
    url: Link


class Quiz(Entry):
    question: str
    answers: list[str] = Field(min_length=2)
    correct: int = Field(ge=0, strict=True)
    explanation: str
    sourceLabel: str
    sourceUrl: Link


class Territory(Entry):
    id: str
    name: str
    capital: str
    leader: str
    role: str
    assembly: str
    structure: str
    fact: str
    source: Link
    verified: date
    leaderVerified: date | None = None


class Country(Entry):
    code: Literal["fr", "us"]
    name: str
    flag: str
    system: str
    subtitle: str
    headline: str
    keyIdea: str
    electionIntro: str
    elections: list[Level] = Field(min_length=1)
    levels: list[Level] = Field(min_length=4, max_length=4)
    institutions: list[Institution] = Field(min_length=1)
    lawSteps: list[Step] = Field(min_length=1)
    terms: list[Term] = Field(min_length=1)
    quizzes: list[Quiz] = Field(min_length=1)
    sources: list[Source] = Field(min_length=1)
    territories: list[Territory]

    @model_validator(mode="after")
    def check_references(self):
        if sorted(t.id for t in self.territories) != sorted(AREAS[self.code].split()):
            raise ValueError("Identifiants incompatibles avec la carte")
        for quiz in self.quizzes:
            if quiz.correct >= len(quiz.answers) or quiz.sourceUrl not in {s.url for s in self.sources}:
                raise ValueError("Question sans réponse ou source valide")
        return self


class Catalog(Entry):
    schemaVersion: Literal[1]
    revision: int = Field(gt=0, strict=True)
    checkedAt: date
    countries: list[Country]

    @model_validator(mode="after")
    def check_countries(self):
        if [c.code for c in self.countries] != ["fr", "us"]:
            raise ValueError("Pays manquants ou ordre incompatible")
        return self


if __name__ == "__main__":
    import sys

    path = Path(sys.argv[1]) if len(sys.argv) > 1 else CATALOG
    edition = Catalog.model_validate_json(path.read_bytes())
    if path != CATALOG and edition.revision <= Catalog.model_validate_json(CATALOG.read_bytes()).revision:
        raise SystemExit("Augmentez la révision avant publication")
    print(f"Catalogue valide, révision {edition.revision}")
