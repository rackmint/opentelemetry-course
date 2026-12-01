#!/usr/bin/env bash
# Head sampling is just two variables. Compare how many spans the Collector ACCEPTS with everything on vs 10%.
set -euo pipefail
cd "$(dirname "$0")/.."
count() { curl -s localhost:8888/metrics | awk '/^otelcol_receiver_accepted_spans/ {s+=$NF} END {print s+0}'; }
window() { local before after; before=$(count); sleep 40; after=$(count); echo $((after - before)); }

./scripts/run.sh 02-collector-docker-compose/otel-collector-config.yaml --profile apps >/dev/null
sleep 12
echo "== parentbased_always_on (the default): counting spans accepted over 40s..."
ALL=$(window); echo "spans accepted: $ALL"

echo; echo "== parentbased_traceidratio at 0.1: recreating the apps..."
OTEL_SAMPLER=parentbased_traceidratio OTEL_SAMPLER_ARG=0.1 docker compose --profile apps up -d --force-recreate checkout inventory >/dev/null
sleep 12
TENTH=$(window); echo "spans accepted: $TENTH"

echo; echo "Roughly a tenth (traffic is bursty, so not exactly). Use the parentbased_ variants: a plain traceidratio in each service makes INDEPENDENT decisions and breaks traces."
echo "Restore the default: docker compose --profile apps up -d --force-recreate checkout inventory"
