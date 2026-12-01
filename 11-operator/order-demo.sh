#!/usr/bin/env bash
# Why the Instrumentation must exist BEFORE the app: create the app first, see NO init container, then restart and see it.
set -euo pipefail
cd "$(dirname "$0")"
kubectl delete -f apps.yaml --ignore-not-found >/dev/null
kubectl delete -f instrumentation.yaml --ignore-not-found >/dev/null
kubectl apply -f namespaces.yaml >/dev/null

echo "== app created BEFORE the Instrumentation resource exists"
kubectl apply -f apps.yaml >/dev/null
kubectl rollout status deploy/checkout -n webapp --timeout=120s >/dev/null
echo "init containers: [$(kubectl get pod -n webapp -l app=checkout -o jsonpath='{.items[0].spec.initContainers[*].name}')]   <- empty: no injection"

echo; echo "== now create the Instrumentation, then RESTART the workload so the pod is recreated"
kubectl apply -f instrumentation.yaml >/dev/null
kubectl rollout restart deploy/checkout -n webapp >/dev/null
kubectl rollout status deploy/checkout -n webapp --timeout=180s >/dev/null
echo "init containers: [$(kubectl get pod -n webapp -l app=checkout -o jsonpath='{.items[0].spec.initContainers[*].name}')]"
