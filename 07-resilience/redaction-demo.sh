#!/usr/bin/env bash
# Two spans: a /healthz span (should be DROPPED) and a normal one carrying an Authorization header and an email
# (the header should be deleted, the email hashed). Then the apps' spans gain the team attribute from the transform.
set -euo pipefail
cd "$(dirname "$0")/.."
./scripts/run.sh 07-resilience/redaction.yaml --profile apps >/dev/null
sleep 8

send() { # name path
  local trace span; trace="$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')"; span="$(od -An -N8 -tx1 /dev/urandom | tr -d ' \n')"
  curl -s -o /dev/null -X POST localhost:4318/v1/traces -H 'Content-Type: application/json' -d "{
    \"resourceSpans\": [{
      \"resource\": { \"attributes\": [{ \"key\": \"service.name\", \"value\": { \"stringValue\": \"demo\" } }] },
      \"scopeSpans\": [{ \"spans\": [{
        \"traceId\": \"$trace\", \"spanId\": \"$span\", \"name\": \"$1\", \"kind\": 2,
        \"startTimeUnixNano\": \"$(date +%s)000000000\", \"endTimeUnixNano\": \"$(( $(date +%s) + 1 ))000000000\",
        \"attributes\": [
          { \"key\": \"url.path\", \"value\": { \"stringValue\": \"$2\" } },
          { \"key\": \"http.request.header.authorization\", \"value\": { \"stringValue\": \"Bearer SECRET\" } },
          { \"key\": \"user.email\", \"value\": { \"stringValue\": \"alice@example.com\" } }
        ]
      }] }]
    }]
  }"
}
send "health-probe" "/healthz"
send "real-request" "/orders"
sleep 8
LOG="$(docker compose logs --no-log-prefix collector 2>&1)"
echo "== health-probe (expect: absent: dropped by filter/health)"; echo "$LOG" | grep -c 'health-probe' || true
echo; echo "== real-request: expect NO Authorization header, a HASHED user.email, and deployment.environment.name=production"
echo "$LOG" | grep -A14 'real-request' | grep -E 'authorization|user.email|deployment.environment' || true
echo "$LOG" | grep -B2 -A25 'real-request' | grep -E 'Attributes|user.email|url.path' | head -4
echo; echo "== the apps' spans: the transform added team=payments to checkout's spans"
echo "$LOG" | grep -E 'team' | sort | uniq -c | head -3
