#!/bin/sh
set -eu
if [ "${EDUPO_RELOAD:-false}" = "true" ]; then
    exec uvicorn app.main:app --host 0.0.0.0 --port 8000 --no-access-log --reload
fi
exec uvicorn app.main:app --host 0.0.0.0 --port 8000 --no-access-log --workers "${WEB_CONCURRENCY:-1}"
