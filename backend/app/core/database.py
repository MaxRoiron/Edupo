from .config import DATABASE_URL, settings

from sqlmodel import create_engine, Session

engine = create_engine(
    DATABASE_URL, pool_pre_ping=True,
    pool_size=settings.DB_POOL_SIZE, max_overflow=settings.DB_MAX_OVERFLOW,
    pool_timeout=settings.DB_POOL_TIMEOUT, connect_args={"connect_timeout": 5},
)


def get_session():
    with Session(engine) as session:
        yield session
