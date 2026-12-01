#!/usr/bin/env bash
# Watch memory_limiter refuse data under a tight limit instead of letting the process get OOM-killed.
set -euo pipefail
cd "$(dirname "$0")/.."
./scripts/run.sh 07-resilience/memory-limiter-tight.yaml --profile apps >/dev/null
echo "driving load for 60s..."
for i in $(seq 1 60); do for j in 1 2 3 4 5 6 7 8; do ./scripts/send-test-span.sh burst-$i-$j >/dev/null 2>&1 & done; sleep 1; done; wait
./scripts/funnel.sh | grep -E 'refused|accepted'
docker compose logs --no-log-prefix collector 2>&1 | grep -iE 'memory usage|data refused|soft limit|forcing' | tail -3
echo
echo "Refusals above the soft limit (limit - spike) are backpressure: senders retry or slow down. Above the hard limit it also forces garbage collection."
echo "Real setups: size limits a little below the container's memory limit so the limiter acts before the kernel does."
