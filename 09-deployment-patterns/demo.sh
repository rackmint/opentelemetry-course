#!/usr/bin/env bash
# apps -> agent -> gateway. The gateway's output carries collector.tier=gateway, proving the handoff.
set -euo pipefail
cd "$(dirname "$0")/.."
export OTEL_ENDPOINT=http://agent:4318
docker compose -f compose.yaml -f 09-deployment-patterns/compose.agent-gateway.yaml --profile apps up -d --build agent gateway checkout inventory loadgen
echo "waiting 40s for traffic..."; sleep 40
echo "== the gateway received data forwarded by the agent (collector.tier added by the gateway; host.name added by the agent's resourcedetection)"
docker compose -f compose.yaml -f 09-deployment-patterns/compose.agent-gateway.yaml logs --no-log-prefix gateway 2>&1 \
  | grep -E 'collector.tier|host.name|service.name' | sort | uniq -c | sort -rn | head -8
echo
echo "Restart the gateway and watch the agent's queue absorb the gap:  docker compose -f compose.yaml -f 09-deployment-patterns/compose.agent-gateway.yaml restart gateway"
echo "Back to the single collector: docker compose -f compose.yaml -f 09-deployment-patterns/compose.agent-gateway.yaml down"
