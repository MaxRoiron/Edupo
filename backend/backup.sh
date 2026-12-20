#!/bin/sh
# Container name and destination must be explicit. No scheduled task or data upload.
set -eu
umask 077
db=${1:?Indiquer le conteneur PostgreSQL}
dir=${2:?Indiquer un répertoire de sauvegarde sécurisé}
test -d "$dir"
tmp=$(mktemp "$dir/.edupo-XXXXXX")
trap 'unlink "$tmp"' EXIT
docker exec "$db" sh -ec 'exec pg_dump -U "${POSTGRES_USER:-postgres}" -d "${POSTGRES_DB:?Base à sauvegarder absente}" --format=custom --no-owner --no-acl' > "$tmp"
docker exec -i "$db" pg_restore --list < "$tmp" >/dev/null
dest="$dir/edupo-$(date -u +%Y%m%dT%H%M%SZ).dump"
ln "$tmp" "$dest"
printf '%s\n' "$dest"
