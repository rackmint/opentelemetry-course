#!/usr/bin/env bash
# hostmetrics, the prometheus receiver, and spanmetrics, one at a time.
set -euo pipefail
cd "$(dirname "$0")/.."
echo "== hostmetrics"
./scripts/run.sh 12-logs-and-infra-metrics/hostmetrics.yaml >/dev/null; sleep 15
./scripts/collector-logs.sh "system\.(cpu|memory)|host.name" | sort -u | head -5

echo; echo "== prometheus receiver scraping the Collector's own :8888"
./scripts/run.sh 12-logs-and-infra-metrics/prometheus-scrape.yaml >/dev/null; sleep 20
./scripts/collector-logs.sh "otelcol_|up" | sort -u | head -5

echo; echo "== spanmetrics: request counts and latency histograms derived from the apps' spans"
./scripts/run.sh 12-logs-and-infra-metrics/spanmetrics.yaml --profile apps >/dev/null; sleep 40
./scripts/collector-logs.sh "traces.span.metrics" | sort -u | head -5
echo "(metric names can differ by version, e.g. traces.span.metrics.calls)"
