#!/usr/bin/env bash
# Run the lab's Collector with a chosen config.
#   ./scripts/run.sh <collector-config> [--override <file>] [--profile apps] [--profile backends]
# Examples:
#   ./scripts/run.sh 02-collector-docker-compose/otel-collector-config.yaml
#   ./scripts/run.sh 03-configuration-model/base.yaml --override 03-configuration-model/env/dev.yaml --profile apps
# Paths are relative to the repository root. Two configs are MERGED (guide 03); the override defaults to a harmless no-op.
set -euo pipefail
cd "$(dirname "$0")/.."
CONFIG="${1:?Usage: $0 <collector-config> [--override <file>] [--profile apps|backends]}"; shift
[[ -f "$CONFIG" ]] || { echo "No such config: $CONFIG" >&2; exit 1; }

OVERRIDE="configs/noop.yaml"
PROFILES=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --override) OVERRIDE="$2"; shift 2 ;;
    --profile)  PROFILES+=(--profile "$2"); shift 2 ;;
    *) echo "Unknown option: $1" >&2; exit 1 ;;
  esac
done

export COLLECTOR_CONFIG="$CONFIG" COLLECTOR_OVERRIDE="$OVERRIDE"
# shellcheck disable=SC2068
docker compose ${PROFILES[@]+"${PROFILES[@]}"} up -d --build
# a config change needs a Collector restart (it reads its file at startup)
docker compose up -d --force-recreate --no-deps collector
echo
echo "Collector running with: $CONFIG (+ $OVERRIDE)"
echo "Health:  curl -s localhost:13133      Logs:  ./scripts/collector-logs.sh"
