#!/usr/bin/env bash
# TLS on the receiver, then mutual TLS: what a client sees with and without the right credentials.
set -uo pipefail
cd "$(dirname "$0")/.."
./13-backends-and-security/make-certs.sh
C=13-backends-and-security/certs
post() { curl -s -o /dev/null -w '%{http_code}' -X POST https://localhost:4318/v1/traces -H 'Content-Type: application/json' -d '{}' "$@" 2>/dev/null || true; }

./scripts/run.sh 13-backends-and-security/tls-receiver.yaml >/dev/null; sleep 6
echo "== TLS receiver"
printf 'plain http to a TLS port:              '; curl -s -o /dev/null -w '%{http_code}' -X POST http://localhost:4318/v1/traces -d '{}' 2>/dev/null || echo "(connection error/empty reply)"; echo
printf 'https, trusting the CA:                '; post --cacert $C/ca.crt; echo "   (200 = accepted)"
printf 'https, no CA (verification fails):     '; post; echo "   (000 = certificate verify failed)"

./scripts/run.sh 13-backends-and-security/mtls-receiver.yaml >/dev/null; sleep 6
echo; echo "== mutual TLS receiver"
printf 'https + CA, NO client certificate:     '; post --cacert $C/ca.crt; echo "   (rejected: client cert required)"
printf 'https + CA + client certificate:       '; post --cacert $C/ca.crt --cert $C/client.crt --key $C/client.key; echo "   (200 = accepted)"
