"""Exercise both installation paths only on throwaway PostgreSQL test databases."""
import os
import subprocess
import sys
import uuid
from contextlib import contextmanager

from sqlalchemy import create_engine, inspect, text
from app.core import settings


@contextmanager
def temporary_database():
    engine = create_engine(settings.DATABASE_URL, isolation_level="AUTOCOMMIT")
    if not engine.url.database.startswith("edupo_test"):
        raise RuntimeError("Une base de tests Édupo est requise")
    name = "edupo_test_migration_" + uuid.uuid4().hex
    with engine.connect() as admin:
        admin.exec_driver_sql(f'CREATE DATABASE "{name}"')
        db = create_engine(engine.url.set(database=name))
        try:
            yield db, dict(os.environ, POSTGRES_DB=name)
        finally:
            db.dispose()
            admin.exec_driver_sql(f'DROP DATABASE "{name}"')
    engine.dispose()


def migrate(staged):
    with temporary_database() as (db, env):
        def run(*args):
            subprocess.run([sys.executable, *args], env=env, check=True)

        if staged:
            run("-m", "alembic", "upgrade", "ed20261219")
            run("seed_data.py")
        run("-m", "alembic", "upgrade", "head")
        run("seed_data.py")
        with db.connect() as conn:
            assert conn.scalar(text("SELECT count(*) FROM country WHERE iso_code='FR'")) == 1
            conn.execute(text("SELECT status, started_at FROM lawrefresh LIMIT 1"))
            schema = inspect(conn)
            return {
                table: (schema.get_columns(table), schema.get_indexes(table),
                        schema.get_unique_constraints(table), schema.get_foreign_keys(table))
                for table in schema.get_table_names()
            }


if __name__ == "__main__":
    import json
    def snapshot(staged):
        return json.dumps(migrate(staged), default=str, sort_keys=True)
    if snapshot(False) != snapshot(True):
        raise RuntimeError("Les deux schémas ont divergé")
    print("Installation et mise à niveau cohérentes.")
