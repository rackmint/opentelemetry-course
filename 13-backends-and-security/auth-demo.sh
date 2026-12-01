#!/usr/bin/env bash
# Token authentication on the receiver.
set -uo pipefail
cd "$(dirname "$0")/.."
TOKEN="$(grep -E '^INGEST_TOKEN=' .env 2>/dev/null | cut -d= -f2 || true)"; TOKEN="${TOKEN:-lab-ingest-token}"
./scripts/run.sh 13-backends-and-security/auth-receiver.yaml >/dev/null; sleep 6
post() { curl -s -o /dev/null -w '%{http_code}' -X POST http://localhost:4318/v1/traces -H 'Content-Type: application/json' -d '{}' "$@"; }
printf 'no token:                 '; post; echo "   (401 expected)"
printf 'wrong token:              '; post -H 'Authorization: Bearer wrong'; echo "   (401 expected)"
printf 'correct token:            '; post -H "Authorization: Bearer $TOKEN"; echo "   (200 expected)"
echo
echo "A Collector reachable by anything you don't control needs TLS AND authentication. SDKs send the token with OTEL_EXPORTER_OTLP_HEADERS=authorization=Bearer <token>."
