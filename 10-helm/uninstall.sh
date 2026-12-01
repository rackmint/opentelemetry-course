#!/usr/bin/env bash
set -uo pipefail
for r in otel-agent otel-cluster otel-gateway; do helm uninstall "$r" -n observability; done
kubectl delete namespace observability --ignore-not-found
