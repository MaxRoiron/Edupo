from pathlib import Path
from pydantic import Field
from pydantic import computed_field
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    POSTGRES_USER: str
    POSTGRES_PASSWORD: str
    POSTGRES_SERVER: str
    POSTGRES_PORT: int = 5432
    POSTGRES_DB: str

    SECRET_KEY: str
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 30

    LAW_SOURCE_CACHE_DIR: str = ".cache/laws"
    LAW_SYNC_ENABLED: bool = False
    LAW_SYNC_DEDICATED: bool = False
    CORS_ORIGINS: list[str] = []
    ALLOW_LOCAL_DEV_ORIGINS: bool = False
    GOOGLE_REDIRECT_URI: str | None = None
    MATCHING_ENABLED: bool = False
    MATCH_MIN_VOTES: int = Field(default=5, ge=2)
    AUTH_REQUESTS_PER_MINUTE: int = Field(default=20, ge=1)
    DB_POOL_SIZE: int = Field(default=5, ge=1)
    DB_MAX_OVERFLOW: int = Field(default=3, ge=0)
    DB_POOL_TIMEOUT: int = Field(default=5, ge=1)
    POLITICAL_CATALOG_PATH: str = str(Path(__file__).resolve().parents[2] / "catalog" / "political_parties_2027.json")
    LAW_SYNC_INTERVAL_SECONDS: int = 21600
    LAW_SYNC_COOLDOWN_SECONDS: int = 60
    LAW_LEGISLATURE: int = 17
    LAW_SYNC_TIMEOUT_SECONDS: int = 30

    @computed_field
    @property
    def DATABASE_URL(self) -> str:
        return f"postgresql+psycopg2://{self.POSTGRES_USER}:{self.POSTGRES_PASSWORD}@{self.POSTGRES_SERVER}:{self.POSTGRES_PORT}/{self.POSTGRES_DB}"


settings = Settings()
DATABASE_URL = settings.DATABASE_URL
