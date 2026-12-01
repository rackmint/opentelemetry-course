#!/usr/bin/env bash
# Install the Operator with Helm. Pin the chart version you have tested:   OPERATOR_CHART_VERSION=<version> ./11-operator/install-operator.sh
set -euo pipefail
cd "$(dirname "$0")"
helm repo add open-telemetry https://open-telemetry.github.io/opentelemetry-helm-charts >/dev/null 2>&1 || true
helm repo update >/dev/null
if [[ -z "${OPERATOR_CHART_VERSION:-}" ]]; then echo "Set OPERATOR_CHART_VERSION. Recent versions:"; helm search repo open-telemetry/opentelemetry-operator --versions | head -6; exit 1; fi

helm upgrade --install my-opentelemetry-operator open-telemetry/opentelemetry-operator \
  --namespace opentelemetry-operator-system --create-namespace --version "$OPERATOR_CHART_VERSION" \
  -f values-operator.yaml
kubectl -n opentelemetry-operator-system rollout status deploy --timeout=180s
