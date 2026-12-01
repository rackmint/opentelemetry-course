#!/usr/bin/env bash
# Survive a backend outage AND a Collector restart. Needs Docker with several GB free (Tempo runs too).
#   1. normal operation  2. stop Tempo: the queue grows  3. restart the Collector: the PERSISTENT queue survives
#   4. start Tempo: it drains and the traces appear
set -euo pipefail
cd "$(dirname "$0")/.."
CONFIG="${1:-07-resilience/persistent-queue.yaml}"
queue() { curl -s localhost:8888/metrics | awk '/^otelcol_exporter_queue_size/ {print $NF; exit}'; }

echo "Using $CONFIG   (try baseline.yaml to see the in-memory queue lose data on restart)"
./scripts/run.sh "$CONFIG" --profile apps --profile backends >/dev/null
echo "waiting for Tempo and traffic..."; sleep 40
echo "== 1. normal: traces in Tempo"; curl -s 'localhost:3200/api/search?limit=3' | head -c 300; echo

echo; echo "== 2. stop Tempo: the exporter queue buffers batches"
docker compose stop tempo >/dev/null
sleep 45
echo "queue size: $(queue)"; ./scripts/funnel.sh | grep -E 'send_failed|queue' | head -4

echo; echo "== 3. restart the Collector while Tempo is down (a crash)"
docker compose restart collector >/dev/null
sleep 15
echo "queue size after restart: $(queue)   (persistent queue: restored from disk; in-memory queue: back to 0 = data lost)"

echo; echo "== 4. start Tempo again: Fluent catch-up"
docker compose start tempo >/dev/null
sleep 60
echo "queue size: $(queue)"; ./scripts/funnel.sh | grep -E 'sent_spans' | head -2
curl -s 'localhost:3200/api/search?limit=3' | head -c 300; echo
echo
echo "Data can STILL be lost if the disk fills or fails, or the backend stays down past max_elapsed_time: monitor disk and queue size."
