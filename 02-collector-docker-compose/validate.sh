#!/usr/bin/env bash
# Validate the config WITHOUT starting the Collector: unknown components, bad syntax, pipelines referencing undefined components.
# A clean exit does not prove a backend is reachable.
set -euo pipefail
cd "$(dirname "$0")"
docker run --rm -v "$PWD/otel-collector-config.yaml:/etc/otelcol/config.yaml:ro" \
  "otel/opentelemetry-collector-contrib:${OTEL_VERSION:-0.163.0}" validate --config=/etc/otelcol/config.yaml
echo "config is valid"
