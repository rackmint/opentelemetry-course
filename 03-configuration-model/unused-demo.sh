#!/usr/bin/env bash
# Prove "configured is not enabled": only the exporter listed in the pipeline prints.
set -euo pipefail
cd "$(dirname "$0")/.."
./scripts/run.sh 03-configuration-model/unused-component.yaml >/dev/null
sleep 3
./scripts/send-test-span.sh unused-demo | tail -2
sleep 2
echo; echo "== Collector log: only the basic 'debug' exporter fired (a one-line summary, not the detailed dump 'debug/never-used' would print)"
./scripts/collector-logs.sh "unused-demo|spans|Traces" | tail -5
echo; echo "Now add debug/never-used to the pipeline's exporters list, restart, and the detailed output appears."
