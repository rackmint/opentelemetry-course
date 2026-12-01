#!/usr/bin/env bash
# Did injection work? An init container named opentelemetry-auto-instrumentation on the app pod means yes.
set -uo pipefail
echo "== init containers on the checkout pod (expect opentelemetry-auto-instrumentation)"
kubectl get pod -n webapp -l app=checkout -o jsonpath='{.items[0].spec.initContainers[*].name}'; echo
echo "== init containers on the inventory pod"
kubectl get pod -n webapp -l app=inventory -o jsonpath='{.items[0].spec.initContainers[*].name}'; echo
echo; echo "== environment the Operator injected into checkout"
kubectl exec -n webapp deploy/checkout -- env 2>/dev/null | grep -E '^OTEL_|PYTHONPATH' | head -8
sleep 10
echo; echo "== spans in the Collector's debug output (service.name)"
kubectl logs -n observability deploy/demo-collector 2>/dev/null | grep -o 'service.name: Str([a-z]*)' | sort | uniq -c
