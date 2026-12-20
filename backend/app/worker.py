"""Run as a single service, independently of HTTP replicas."""
import asyncio

from .core import settings
from .modules.law.scraper import periodic_law_scraper
from .modules.political_party.watch import periodic_watch


async def run():
    await asyncio.gather(periodic_law_scraper(), periodic_watch())


if __name__ == "__main__":
    if not settings.LAW_SYNC_ENABLED:
        raise SystemExit("Set LAW_SYNC_ENABLED=true for the worker")
    asyncio.run(run())
