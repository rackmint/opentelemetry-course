#!/usr/bin/env bash
# Run the two-tier topology and check TRACE LOCALITY: each sampled trace should appear on exactly ONE sampler replica, with both services' spans.
set -euo pipefail
cd "$(dirname "$0")/.."
export OTEL_ENDPOINT=http://lb:4318
docker compose -f compose.yaml -f 08-sampling/compose.tiers.yaml --profile apps up -d --build lb sampler checkout inventory loadgen
echo "collecting for 90s (decision_wait is 10s)..."; sleep 90
docker compose -f compose.yaml -f 08-sampling/compose.tiers.yaml logs --no-color sampler 2>&1 | python3 08-sampling/trace-locality.py
echo
echo "Restore the single-collector lab:  docker compose -f compose.yaml -f 08-sampling/compose.tiers.yaml down; ./scripts/run.sh 02-collector-docker-compose/otel-collector-config.yaml --profile apps"
