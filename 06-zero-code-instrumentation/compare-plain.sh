#!/usr/bin/env bash
# The same two apps with NO agent: the Collector receives nothing from them.
set -uo pipefail
cd "$(dirname "$0")/.."
export COLLECTOR_CONFIG=02-collector-docker-compose/otel-collector-config.yaml
docker compose -f compose.yaml -f 06-zero-code-instrumentation/compose.plain.yaml --profile apps up -d --build >/dev/null
docker compose up -d --force-recreate --no-deps collector >/dev/null
sleep 20
curl -s localhost:8081/ >/dev/null; sleep 8
echo "== spans accepted by the Collector from the PLAIN apps:"; ./scripts/funnel.sh | grep accepted_spans || echo "(none)"
echo; echo "Restore the instrumented apps: ./scripts/run.sh 02-collector-docker-compose/otel-collector-config.yaml --profile apps"
