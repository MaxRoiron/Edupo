"""Bounded per-process guard. Also enforce a shared limit at the public proxy."""
from collections import OrderedDict, deque
from threading import Lock
from time import monotonic
from fastapi import HTTPException, Request
from .config import settings

_recent = OrderedDict()
_lock = Lock()


def limit_auth(request: Request):
    key = request.client.host if request.client else "unknown"
    with _lock:
        now = monotonic()
        bucket = _recent.pop(key, deque())
        _recent[key] = bucket
        if len(_recent) > 10000:
            _recent.popitem(last=False)
        while bucket and now - bucket[0] >= 60:
            bucket.popleft()
        if len(bucket) >= settings.AUTH_REQUESTS_PER_MINUTE:
            raise HTTPException(429, "Trop de tentatives", headers={"Retry-After": "60"})
        bucket.append(now)
