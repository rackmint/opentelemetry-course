#!/usr/bin/env bash
# Send one OTLP/HTTP span to the Collector with plain curl. A 200 with {} means accepted.
#   ./scripts/send-test-span.sh [name] [endpoint]
set -euo pipefail
NAME="${1:-hello}"; ENDPOINT="${2:-http://localhost:4318}"
TRACE="$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')"; SPAN="$(od -An -N8 -tx1 /dev/urandom | tr -d ' \n')"
NOW="$(date +%s)000000000"; LATER="$(( $(date +%s) + 1 ))000000000"
curl -s -w '\nHTTP %{http_code}\n' -X POST "$ENDPOINT/v1/traces" -H 'Content-Type: application/json' -d "{
  \"resourceSpans\": [{
    \"resource\": { \"attributes\": [{ \"key\": \"service.name\", \"value\": { \"stringValue\": \"demo\" } }] },
    \"scopeSpans\": [{ \"spans\": [{
      \"traceId\": \"$TRACE\", \"spanId\": \"$SPAN\", \"name\": \"$NAME\", \"kind\": 1,
      \"startTimeUnixNano\": \"$NOW\", \"endTimeUnixNano\": \"$LATER\"
    }] }]
  }]
}"
echo "traceId: $TRACE"
