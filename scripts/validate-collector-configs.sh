#!/usr/bin/env bash
# Validate every runnable Collector config with the Collector itself (needs Docker): `otelcol-contrib validate`.
# Skips the deliberately broken ones in 15-troubleshooting/broken-configs (those are expected to fail).
set -uo pipefail
cd "$(dirname "$0")/.."
IMAGE="otel/opentelemetry-collector-contrib:${OTEL_VERSION:-0.163.0}"
ENVS=(-e INGEST_TOKEN=x -e BACKEND_TOKEN=x -e OTLP_ENDPOINT=h:4317 -e K8S_NODE_NAME=n -e OTEL_EXPORTER_OTLP_ENDPOINT=http://x:4318)

[[ -x 13-backends-and-security/make-certs.sh ]] && 13-backends-and-security/make-certs.sh >/dev/null 2>&1 || true
fail=0
check() { # label, config...
  local label="$1"; shift; local args=()
  for c in "$@"; do args+=(--config="file:/work/$c"); done
  if docker run --rm "${ENVS[@]}" -v "$PWD:/work:ro" "$IMAGE" validate "${args[@]}" >/dev/null 2>&1; then echo "ok    $label"; else echo "FAIL  $label"; fail=1; fi
}

for f in 0[2-9]-*/*.yaml 1[0-5]-*/*.yaml; do
  case "$f" in
    */compose*|*/values*|*/kubernetes/*|*/builder-config*|*/otel-config.yaml|*/instrumentation*|*/collector.yaml|*/netpol*|*/flux*) continue ;;
    */broken-configs/*) continue ;;
    03-configuration-model/env/*|*/tier1.yaml|*/tier2.yaml|*/agent.yaml|*/gateway.yaml) continue ;;
  esac
  grep -q '^service:' "$f" 2>/dev/null && grep -qE '^(receivers|exporters):' "$f" && check "$f" "$f"
done
check "03 merged: base + dev"  03-configuration-model/base.yaml 03-configuration-model/env/dev.yaml
check "03 merged: base + prod" 03-configuration-model/base.yaml 03-configuration-model/env/prod.yaml
for f in 08-sampling/tier1.yaml 08-sampling/tier2.yaml 09-deployment-patterns/agent.yaml 09-deployment-patterns/gateway.yaml \
         09-deployment-patterns/kubernetes/agent-config.yaml 09-deployment-patterns/kubernetes/gateway-config.yaml \
         12-logs-and-infra-metrics/kubernetes/kubeletstats-config.yaml 12-logs-and-infra-metrics/kubernetes/cluster-config.yaml \
         14-custom-collector-ocb/config.yaml; do
  [[ -f "$f" ]] && check "$f" "$f"
done
exit $fail
