#!/usr/bin/env bash
# Stop every Compose lab in the repo and delete its volumes. Pass --cluster to delete the kind cluster from guides 10/11 too.
set -uo pipefail
cd "$(dirname "$0")/.."
docker compose --profile apps --profile backends down -v --remove-orphans
for f in 08-sampling/compose.tiers.yaml 09-deployment-patterns/compose.agent-gateway.yaml 15-troubleshooting/compose.mismatch.yaml; do
  [[ -f "$f" ]] && docker compose -f compose.yaml -f "$f" --profile apps --profile backends down -v --remove-orphans 2>/dev/null
done
[[ "${1:-}" == "--cluster" ]] && kind delete cluster --name otel-course
echo "Done."
