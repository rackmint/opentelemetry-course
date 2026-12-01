#!/usr/bin/env bash
# Send a span to the gateway through a port-forward and find it in the gateway's debug output.
set -euo pipefail
cd "$(dirname "$0")/.."
kubectl port-forward -n observability svc/otel-gateway-opentelemetry-collector 4318:4318 >/dev/null 2>&1 &
PF=$!; sleep 3
./scripts/send-test-span.sh helm-test
kill $PF 2>/dev/null; sleep 6
kubectl logs -n observability -l app.kubernetes.io/instance=otel-gateway --tail=60 | grep -B2 -A6 helm-test | head -16
