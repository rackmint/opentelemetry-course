#!/usr/bin/env bash
# Pods, a health check through a port-forward, and recent logs. Release names follow your helm release names.
set -uo pipefail
kubectl get pods -n observability
POD="$(kubectl get pods -n observability -l app.kubernetes.io/instance=otel-gateway -o jsonpath='{.items[0].metadata.name}')"
kubectl port-forward -n observability "pod/$POD" 13133:13133 >/dev/null 2>&1 &
PF=$!; sleep 3
echo; echo "== health_check"; curl -s localhost:13133; echo
kill $PF 2>/dev/null
echo; echo "== gateway log (a crash loop here usually names the unknown component or the mis-indented key)"
kubectl logs -n observability "$POD" | tail -8
echo
echo "A pod that crash-loops: the image lacks a component your config references, or a value is indented under the wrong key. Check with: helm get values <release> -n observability"
