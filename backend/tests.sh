#!/bin/sh
set -eu
cd "$(dirname "$0")"
trap 'docker compose -f docker-compose.test.yml down -v' EXIT
docker compose -f docker-compose.test.yml up --build --abort-on-container-exit --exit-code-from backend
