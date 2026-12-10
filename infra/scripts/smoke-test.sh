#!/usr/bin/env bash
# Smoke test pasca-deploy / staging TIDORE HUB
# Lulus bila: /healthz API OK, katalog komoditas dapat diambil (API hidup), auth menolak dengan benar.
set -euo pipefail
BASE="${API_BASE:-http://localhost:8080}"
FAIL=0

check() {
  local name="$1" url="$2" expected="$3"
  local code
  code="$(curl -s -o /tmp/smoke-body.json -w '%{http_code}' -H 'Content-Type: application/json' \
    -X POST -d '{"username":"__tidore_smoke_probe__","sandi":"__tidore_smoke_probe__"}' \
    "${BASE}/api/v1/auth/masuk" || true)"
  # /healthz
  code="$(curl -s -o /dev/null -w '%{http_code}' "${BASE}/healthz" || true)"
  if [ "$code" != "200" ]; then echo "GAGAL: /healthz -> ${code}"; FAIL=1; fi

  code="$(curl -s -o /dev/null -w '%{http_code}' -H 'Content-Type: application/json' \
    -X POST -d '{"username":"__tidore_smoke_probe__","sandi":"__tidore_smoke_probe__"}' \
    "${BASE}/api/v1/auth/masuk" || true)"
  if [[ "$code" != "400" && "$code" != "401" && "$code" != "422" && "$code" != "429" ]]; then
    echo "GAGAL: /api/v1/auth/masuk probe -> ${code}"; FAIL=1
  fi

  code="$(curl -s -o /tmp/smoke-body.json -w '%{http_code}' -H 'Content-Type: application/json' \
    -X GET "${BASE}/api/v1/spice/commodities" || true)"
  if [ "$code" != "200" ]; then echo "GAGAL: GET /api/v1/spice/commodities -> ${code}"; FAIL=1; fi
}

check
if [ "$FAIL" -ne 0 ]; then exit 1; fi
echo "SMOKE TEST LULUS"
