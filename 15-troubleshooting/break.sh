#!/usr/bin/env bash
# Reproduce one failure and look for the symptom the guide describes.
#   ./break.sh unused-exporter | wrong-name | unknown-component | signal-mismatch | localhost-bound | filter-drops-everything | protocol-mismatch
set -uo pipefail
cd "$(dirname "$0")/.."
IMAGE="otel/opentelemetry-collector-contrib:${OTEL_VERSION:-0.163.0}"
NAME="${1:-}"
validate() { docker run --rm -v "$PWD:/work:ro" "$IMAGE" validate --config="file:/work/15-troubleshooting/broken-configs/$1.yaml" 2>&1 | tail -4; }

case "$NAME" in
  wrong-name|unknown-component|signal-mismatch)
    echo "== otelcol validate (Step 0): catches this BEFORE you run anything"
    validate "$NAME"
    case "$NAME" in
      wrong-name)        echo "-> the pipeline names an exporter that isn't configured: names must match exactly, including the /suffix." ;;
      unknown-component) echo "-> unknown component: a typo, or it isn't in the image you chose (core vs contrib vs k8s)." ;;
      signal-mismatch)   echo "-> the component doesn't support this pipeline's signal." ;;
    esac ;;
  unused-exporter|localhost-bound|filter-drops-everything)
    ./scripts/run.sh "15-troubleshooting/broken-configs/$NAME.yaml" --profile apps >/dev/null
    echo "running; waiting 40s for traffic..."; sleep 40
    echo "== health (Step 5):"; curl -s localhost:13133; echo
    echo "== funnel (Step 5):"; ./scripts/funnel.sh | grep -E 'accepted|sent|refused|failed' | head -6
    echo "== Collector log tail (Step 4):"; ./scripts/collector-logs.sh | tail -4
    case "$NAME" in
      unused-exporter)         echo "-> the config validates and runs; otlp/tempo is defined but not in any pipeline, so it never sends (step 3: is the pipeline wired up?)." ;;
      localhost-bound)         echo "-> accepted is ZERO: the receiver is bound to localhost, unreachable from other containers (step 2: is the receiver reachable?)." ;;
      filter-drops-everything) echo "-> accepted rises but nothing is printed: a processor dropped the data (step 4: use the debug exporter; suspect filter or tail_sampling)." ;;
    esac ;;
  protocol-mismatch)
    ./04-sdk-env-vars/mismatch-demo.sh ;;
  *) echo "Usage: $0 unused-exporter|wrong-name|unknown-component|signal-mismatch|localhost-bound|filter-drops-everything|protocol-mismatch" >&2; exit 1 ;;
esac
echo; echo "Restore the lab:  ./scripts/run.sh 02-collector-docker-compose/otel-collector-config.yaml --profile apps"
