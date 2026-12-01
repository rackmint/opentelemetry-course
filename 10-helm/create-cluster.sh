#!/usr/bin/env bash
# Local kind cluster for guides 10 and 11 (needs Docker and kind).
set -euo pipefail
kind create cluster --name otel-course
kubectl cluster-info --context kind-otel-course
