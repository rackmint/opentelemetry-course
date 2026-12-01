#!/usr/bin/env bash
# Build the PLAIN app images (no OpenTelemetry in them: the Operator injects the agent) and load them into the kind cluster.
set -euo pipefail
cd "$(dirname "$0")/.."
docker build --target plain -t otel-course/checkout:plain apps/python-app
docker build --target plain -t otel-course/inventory:plain apps/node-app
kind load docker-image otel-course/checkout:plain otel-course/inventory:plain --name otel-course
