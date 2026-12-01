#!/usr/bin/env bash
# filelog: parsed JSON severity/timestamp, a recombined multi-line stack trace, and position tracking across restarts.
set -euo pipefail
cd "$(dirname "$0")/.."
./scripts/run.sh 12-logs-and-infra-metrics/filelog.yaml >/dev/null
sleep 8
echo "== the JSON log: severity and timestamp PARSED from the fields (look at Timestamp and SeverityText)"
./scripts/collector-logs.sh "SeverityText|payment failed" | head -6
echo; echo "== the multi-line log: each stack trace arrives as ONE record (recombine), not one record per line"
./scripts/collector-logs.sh "unhandled exception|Traceback|ConnectionError|second failure" | head -8

echo; echo "== append a new line, restart the Collector: file_storage means only the NEW line is read, nothing is re-sent or skipped"
echo '{"time":"2026-11-23T10:05:00.000Z","level":"INFO","msg":"appended after restart"}' >> 12-logs-and-infra-metrics/sample-logs/app.log
docker compose restart collector >/dev/null; sleep 8
./scripts/collector-logs.sh "appended after restart|payment failed" | head -4
echo
echo "(The sample file now has an extra line: git checkout 12-logs-and-infra-metrics/sample-logs/app.log to reset it.)"
echo "On Kubernetes, container logs live under /var/log/pods/*/*/*.log: use the chart's logsCollection preset (guide 10) instead of hand-writing this."
