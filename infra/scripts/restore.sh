#!/usr/bin/env bash
# Restore backup pra-deploy TIDORE HUB (staging/produksi lokal) — desain infra: pgBackRest
# Penggunaan: ./infra/scripts/restore.sh <file.dump>
set -euo pipefail

DUMP="${1:?Gunakan: ./infra/scripts/restore.sh <file.dump>}"
TIMESTAMP="$(date -u +%Y%m%dT%H%M%SZ)"
TARGET_DB="${PGDB:-tidorehub}"

pg_restore -c -h "${PGHOST:-127.0.0.1}" -p "${PGPORT:-5432}" -U "${PGUSER:-tidorehub}" -d "${TARGET_DB}" "$DUMP"
echo "Restore selesai memori target DB: ${TARGET_DB}"
