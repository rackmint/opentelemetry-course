#!/usr/bin/env bash
# Read the Collector's OWN metrics (port 8888) as a funnel: received -> refused/dropped -> sent / failed, plus queue depth.
# Metric names have been adjusted between releases (with or without _total); this matches either.
set -uo pipefail
curl -s localhost:8888/metrics | grep -E '^otelcol_(receiver_(accepted|refused)|processor_dropped|exporter_(sent|send_failed|queue_size|queue_capacity))' \
  | sed -E 's/\{[^}]*(receiver|exporter|processor)="([^"]*)"[^}]*\}/ [\1=\2]/' | sort
echo
echo "accepted rising + sent flat  -> look at the exporter/backend.   refused -> memory_limiter.   queue_size near capacity -> backend slow or down."
