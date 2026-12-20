import datetime
from typing import Annotated
from pydantic import BaseModel, Field, AfterValidator, StringConstraints
from ..consents import VERSION


def check_password(value: str) -> str:
    if len(value.encode()) > 72:
        raise ValueError("Le mot de passe dépasse 72 octets.")
    return value


Password = Annotated[str, Field(min_length=12), AfterValidator(check_password)]
Email = Annotated[str, StringConstraints(strip_whitespace=True, max_length=254, pattern=r"^[^@\s]+@[^@\s]+\.[^@\s]+$")]
Name = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=100)]



class UserCreate(BaseModel):
    username: Name
    email: Email
    password: Password
    terms_version: str = Field(pattern="^" + VERSION + "$")


class UserView(BaseModel):
    id: int
    username: str
    email: str
    role: str
    ggid: str | None
    created_at: datetime.datetime

class AdminUserView(BaseModel):
    id: int
    username: str
    email: str
    role: str
    created_at: datetime.datetime

class UserUpdate(BaseModel):
    username: Name | None = None
    email: Email | None = None
    password: Password | None = None


class LoginRequest(BaseModel):
    email: str
    password: str

class Token(BaseModel):
    access_token: str
    token_type: str

class TokenData(BaseModel):
    email: str | None = None
