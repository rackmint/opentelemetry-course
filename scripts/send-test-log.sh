#!/usr/bin/env bash
# Send one OTLP/HTTP log record with plain curl.
set -euo pipefail
ENDPOINT="${1:-http://localhost:4318}"
curl -s -w '\nHTTP %{http_code}\n' -X POST "$ENDPOINT/v1/logs" -H 'Content-Type: application/json' -d "{
  \"resourceLogs\": [{
    \"resource\": { \"attributes\": [{ \"key\": \"service.name\", \"value\": { \"stringValue\": \"demo\" } }] },
    \"scopeLogs\": [{ \"logRecords\": [{
      \"timeUnixNano\": \"$(date +%s)000000000\", \"severityText\": \"INFO\", \"body\": { \"stringValue\": \"hello from curl\" }
    }] }]
  }]
}"
