#!/usr/bin/env bash
# Send a request and prove the agents produced spans, across BOTH services, in ONE trace. Needs the apps profile running.
set -uo pipefail
cd "$(dirname "$0")/.."
./scripts/run.sh 02-collector-docker-compose/otel-collector-config.yaml --profile apps >/dev/null
sleep 15
echo "== one request through checkout (Python) -> inventory (Node)"
curl -s localhost:8081/ ; echo
sleep 8

LOG="$(docker compose logs --no-log-prefix collector 2>&1)"
echo; echo "== services that produced telemetry (from the Collector's debug output)"
echo "$LOG" | grep -o 'service.name: Str([a-z]*)' | sort | uniq -c
echo; echo "== trace IDs seen in spans: the SAME trace ID across services means context propagation works"
echo "$LOG" | grep -E 'Trace ID' | sort | uniq -c | sort -rn | head -3
echo; echo "== span names the agents created, with no code changes"
echo "$LOG" | grep -E '^\s+Name\s+:' | sort | uniq -c | sort -rn | head -8
echo; echo "No spans? Check in order: endpoint/port match the protocol, the pipeline lists the otlp receiver, the app resolves the Collector's hostname, OTEL_SDK_DISABLED isn't set (guide 15)."
