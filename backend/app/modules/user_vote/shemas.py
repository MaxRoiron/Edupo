from pydantic import BaseModel
from datetime import datetime

class UserVoteCreate(BaseModel):
    user_id: int
    law_id: int
    position_id: int

class UserVoteUpdate(BaseModel):
    user_id: int | None = None
    law_id: int | None = None
    position_id: int | None = None

class UserVoteView(BaseModel):
    id: int
    user_id: int
    law_id: int
    position_id: int


class AssemblyVoteSummary(BaseModel):
    pour: int
    contre: int
    abstentions: int
    votants: int
    sort: str
    vote_date: str | None = None


class MyVoteItem(BaseModel):
    law_id: int
    title: str
    short_title: str | None
    category: str | None
    status: str
    activity_at: datetime | None
    is_active: bool
    position: str
    voted_at: datetime | None
    assembly: AssemblyVoteSummary | None


class VotePage(BaseModel):
    items: list[MyVoteItem]
    total: int
    with_results: int
    has_undated: bool
