#!/usr/bin/env bash
# THE most common SDK mistake: protocol and port don't match (gRPC to 4318, or HTTP to 4317).
set -uo pipefail
cd "$(dirname "$0")/.."
./scripts/run.sh 02-collector-docker-compose/otel-collector-config.yaml --profile apps >/dev/null
sleep 5
echo "== broken: OTEL_EXPORTER_OTLP_PROTOCOL=grpc but the endpoint is the HTTP port 4318"
OTEL_PROTOCOL=grpc OTEL_ENDPOINT=http://collector:4318 docker compose --profile apps up -d --force-recreate checkout inventory >/dev/null
sleep 25
docker compose logs --tail 200 checkout 2>&1 | grep -iE 'error|fail|unavailable|export' | tail -4
echo "(no spans arrive: ./scripts/funnel.sh shows receiver_accepted flat)"

echo; echo "== fixed: gRPC goes to 4317..."
OTEL_PROTOCOL=grpc OTEL_ENDPOINT=http://collector:4317 docker compose --profile apps up -d --force-recreate checkout inventory >/dev/null
sleep 25; ./scripts/funnel.sh | grep -E 'accepted_spans' | head -2
echo; echo "Pick protocol and port TOGETHER: grpc -> 4317, http/protobuf -> 4318. Restore the default with: docker compose --profile apps up -d --force-recreate checkout inventory"
