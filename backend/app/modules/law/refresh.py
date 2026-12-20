"""Persist and coalesce requests while leaving all network work to the collector."""
from datetime import UTC, datetime, timedelta

from sqlalchemy.dialects.postgresql import insert
from sqlmodel import Session, select

from ...core import settings, engine
from .model import LawRefresh, LawSyncState


def now():
    return datetime.now(UTC).replace(tzinfo=None)


def utc(stamp):
    return stamp.replace(tzinfo=UTC) if stamp else None


def describe(row):
    if row is None:
        return None
    return {"status": row.status, "requested_at": utc(row.requested_at),
            "started_at": utc(row.started_at), "finished_at": utc(row.finished_at)}


def enqueue(session: Session):
    stamp = now()
    session.exec(insert(LawRefresh).values(
        id=1, status="queued", requested_at=stamp
    ).on_conflict_do_nothing(index_elements=["id"]))
    job = session.exec(select(LawRefresh).where(LawRefresh.id == 1).with_for_update()).one()
    if job.status not in ("queued", "running") and (
        stamp - job.requested_at >= timedelta(seconds=settings.LAW_SYNC_COOLDOWN_SECONDS)
    ):
        job.status, job.requested_at = "queued", stamp
        job.started_at = job.finished_at = None
    result = describe(job)
    session.commit()
    return result


def claim(recover: bool = False):
    # Exactly one worker service. Recover an interrupted run on service restart.
    with Session(engine) as session:
        job = session.exec(select(LawRefresh).where(LawRefresh.id == 1).with_for_update()).first()
        if not job or not (job.status == "queued" or (recover and job.status == "running")):
            return None
        job.status, job.started_at = "running", now()
        stamp = job.started_at
        session.commit()
        return stamp


def finish(stamp, status: str):
    with Session(engine) as session:
        job = session.exec(select(LawRefresh).where(LawRefresh.id == 1).with_for_update()).one()
        if job.status == "running" and job.started_at == stamp:
            job.status = status if status in {"ok", "partial", "failed"} else "queued"
            job.finished_at = now() if job.status != "queued" else None
            session.commit()


def overview(session: Session):
    states = {row.source: row for row in session.exec(select(LawSyncState))}
    threshold = now() - timedelta(seconds=settings.LAW_SYNC_INTERVAL_SECONDS + 1800)
    feeds = {}
    for key in ("sync", "dossiers", "scrutins", "agenda", "organes", "rss"):
        row = states.get(key)
        success = row.last_success_at if row else None
        feeds[key] = {"success_at": utc(success), "attempted_at": utc(row.last_attempt_at) if row else None,
                      "error": bool(row and row.error), "stale": success is None or success < threshold}
    return {"feeds": feeds, "request": describe(session.get(LawRefresh, 1)),
            "can_request": settings.LAW_SYNC_DEDICATED}
