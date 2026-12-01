#!/usr/bin/env bash
# The right ORDER: Collector and Instrumentation first, the applications last (injection happens when a pod is created).
set -euo pipefail
cd "$(dirname "$0")"
kubectl apply -f namespaces.yaml
kubectl apply -f collector.yaml -f instrumentation.yaml
sleep 5
kubectl apply -f apps.yaml
kubectl rollout status deploy/checkout deploy/inventory -n webapp --timeout=240s
kubectl get opentelemetrycollectors,instrumentations -A
