#!/usr/bin/env bash
# Backup pra-deploy TIDORE HUB (staging/produksi lokal) — desain infra: pgBackRest
# Penggunaan: ./infra/scripts/backup-pre-deploy.sh
set -euo pipefail

BACKUP_DIR="${BACKUP_DIR:-/backup}"
TIMESTAMP="$(date -u +%Y%m%dT%H%M%SZ)"
OUT="${BACKUP_DIR}/tidorehub-pre-deploy-${TIMESTAMP}.dump"

mkdir -p "$BACKUP_DIR"
pg_dump -Fc -h "${PGHOST:-127.0.0.1}" -p "${PGPORT:-5432}" -U "${PGUSER:-tidorehub}" -d "${PGDB:-tidorehub}" > "$OUT"
echo "Backup pra-deploy tersimpan: ${OUT} ($(du -h "$OUT" | cut -f1))"
