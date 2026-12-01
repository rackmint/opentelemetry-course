#!/usr/bin/env bash
# Render the manifest for a version and build the image (the Go toolchain runs INSIDE Docker: no local Go needed).
#   OTEL_VERSION=<release> ./14-custom-collector-ocb/build.sh
# The default version is an EXAMPLE: use a current release, and use the same version for the builder and every component.
set -euo pipefail
cd "$(dirname "$0")"
OTEL_VERSION="${OTEL_VERSION:-0.163.0}"
sed "s/__VERSION__/${OTEL_VERSION}/g" builder-config.yaml.tmpl > builder-config.yaml
docker build --build-arg OTEL_VERSION="$OTEL_VERSION" -t otelcol-custom:local .
echo
docker images --format 'table {{.Repository}}:{{.Tag}}\t{{.Size}}' | grep -E 'REPOSITORY|otelcol-custom|opentelemetry-collector-contrib' || true
echo "Compare the size with the contrib image (hundreds of components): you only ship what you use."
