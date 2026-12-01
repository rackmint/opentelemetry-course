#!/usr/bin/env bash
# The injection checklist, in order.
set -uo pipefail
echo "1. is the Instrumentation resource there?"; kubectl get otelinst -A
echo; echo "2. Operator errors? (manager container)"; kubectl logs -n opentelemetry-operator-system deploy/my-opentelemetry-operator -c manager --tail=15 2>&1 | grep -iE 'error|warn' | tail -5 || true
echo; echo "3. events (init container present? created before the app?)"; kubectl get events -n webapp --sort-by=.metadata.creationTimestamp | tail -6
echo; echo "4. annotation on spec.template.metadata.annotations (NOT the Deployment's own metadata) and the language matches the app?"
kubectl get deploy checkout -n webapp -o jsonpath='{.spec.template.metadata.annotations}'; echo
echo; echo "5. endpoint right? A wrong protocol/port or a short Service name across namespaces silently sends nothing."
kubectl get otelinst demo-instrumentation -n webapp -o jsonpath='{.spec.exporter.endpoint}'; echo
