#!/usr/bin/env bash
# Traces to Tempo, logs to Loki, metrics to Prometheus, all through the Collector. Needs Docker with several GB free.
set -euo pipefail
cd "$(dirname "$0")/.."
./scripts/run.sh 13-backends-and-security/backends.yaml --profile apps --profile backends >/dev/null
echo "waiting for the backends and some traffic (60s)..."; sleep 60
echo "== Tempo: recent traces";  curl -s 'localhost:3200/api/search?limit=3' | head -c 400; echo
echo "== Loki: labels (logs from the apps arrive via /otlp)"; curl -s localhost:3100/loki/api/v1/labels | head -c 300; echo
echo "== Prometheus: metric names pushed over OTLP (needs --web.enable-otlp-receiver)"; curl -s localhost:9090/api/v1/label/__name__/values | head -c 300; echo
echo; echo "Grafana (datasources pre-provisioned): http://localhost:3000"
echo "Exporter errors? ./scripts/funnel.sh (otelcol_exporter_send_failed_*) and ./scripts/collector-logs.sh 'error|Exporting failed'"
