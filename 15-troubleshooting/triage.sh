#!/usr/bin/env bash
# The checklist, one hop at a time: app -> receiver -> pipeline -> debug -> Collector's own signals -> backend.
# Usage: ./triage.sh [config-file-the-collector-is-running]
set -uo pipefail
cd "$(dirname "$0")/.."
CONFIG="${1:-${COLLECTOR_CONFIG:-02-collector-docker-compose/otel-collector-config.yaml}}"
IMAGE="otel/opentelemetry-collector-contrib:${OTEL_VERSION:-0.163.0}"
section() { printf '\n\033[1m== %s\033[0m\n' "$*"; }

section "Step 0: validate the config ($CONFIG)"
docker run --rm -e INGEST_TOKEN=x -e BACKEND_TOKEN=x -v "$PWD:/work:ro" "$IMAGE" validate --config="file:/work/$CONFIG" 2>&1 | tail -3 && echo "(clean exit = valid)"

section "Step 1: is the SDK sending? (checkout's own log; look for export errors, wrong protocol/port, localhost)"
docker compose logs --tail 200 checkout 2>&1 | grep -iE 'error|fail|unavailable|refused|export' | tail -4 || echo "(no export errors logged)"
docker compose exec -T checkout env 2>/dev/null | grep -E '^OTEL_(SERVICE_NAME|EXPORTER_OTLP_(ENDPOINT|PROTOCOL)|SDK_DISABLED|TRACES_EXPORTER)' || true

section "Step 2: is the receiver reachable? (HTTP 200 and {} = yes)"
curl -s -i -X POST localhost:4318/v1/traces -H 'Content-Type: application/json' -d '{}' | head -1 || echo "no response: bound to localhost? port not published? wrong config?"

section "Step 5: the Collector's own signals: health and the funnel"
curl -s localhost:13133; echo
./scripts/funnel.sh

section "Step 6: exporter errors in the Collector log (connection refused / deadline / certificate / 401 / 404 / 415)"
docker compose logs --no-log-prefix collector 2>&1 | grep -iE 'error|failed|refused|deadline|certificate|unauthor' | tail -5 || echo "(none)"

echo
echo "Steps 3 and 4 (pipeline wiring, debug exporter) are in the config: is every component in service.pipelines, with names matching EXACTLY, and are lists complete (Helm: lists REPLACE)?"
