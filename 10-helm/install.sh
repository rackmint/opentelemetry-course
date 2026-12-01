#!/usr/bin/env bash
# Install the agent (DaemonSet), the cluster collector (single replica), and a gateway (debug exporter) from the official chart.
# Pin the chart version you have tested:   CHART_VERSION=<version> ./10-helm/install.sh
set -euo pipefail
cd "$(dirname "$0")"
helm repo add open-telemetry https://open-telemetry.github.io/opentelemetry-helm-charts >/dev/null 2>&1 || true
helm repo update >/dev/null
if [[ -z "${CHART_VERSION:-}" ]]; then echo "Set CHART_VERSION. Recent versions:"; helm search repo open-telemetry/opentelemetry-collector --versions | head -6; exit 1; fi

# `mode` is REQUIRED (daemonset | deployment | statefulset); `image.repository` chooses the distribution (the values files set both).
helm upgrade --install otel-agent   open-telemetry/opentelemetry-collector -n observability --create-namespace --version "$CHART_VERSION" -f values-agent.yaml
helm upgrade --install otel-cluster open-telemetry/opentelemetry-collector -n observability --version "$CHART_VERSION" -f values-cluster.yaml
helm upgrade --install otel-gateway open-telemetry/opentelemetry-collector -n observability --version "$CHART_VERSION" -f values-gateway-debug.yaml
kubectl get pods -n observability
