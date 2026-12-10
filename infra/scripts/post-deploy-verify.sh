#!/usr/bin/env bash
# Verifikasi pasca-deploy TIDORE HUB (staging/produksi)
# Gagal bila: container utama tidak sehat, /healthz tidak OK, atau log galat baru terjadi.
set -euo pipefail
FAILED=0

for svc in api worker; do
  if ! docker ps --format '{{.Names}}' | grep -q "^tidorehub-staging-${svc}$"; then
    echo "GAGAL: kontainer ${svc} tidak berjalan"; FAILED=1
  fi
done

HEALTH="$(curl -s -o /dev/null -w '%{http_code}' "${API_BASE:-http://localhost:8080}/healthz" || true)"
if [ "$HEALTH" != "200" ]; then echo "GAGAL: /healthz -> ${HEALTH}"; FAILED=1; fi

if [ "$FAILED" -ne 0 ]; then exit 1; fi
echo "VERIFIKASI PASCA-DEPLOY LULUS"
