#!/usr/bin/env bash
# CI-style checks for a custom build: what's compiled in, does a representative config validate, does a missing component fail loudly, does it run.
set -uo pipefail
cd "$(dirname "$0")"
IMG=otelcol-custom:local
echo "== components compiled in"; docker run --rm "$IMG" components | grep -E 'receivers|processors|exporters|extensions|name:' | head -30

echo; echo "== validate a config that uses only built-in components"
docker run --rm -v "$PWD/config.yaml:/etc/otelcol/config.yaml:ro" "$IMG" validate --config=/etc/otelcol/config.yaml && echo "valid"

echo; echo "== validate a config that references a component NOT built in (expect a failure naming tail_sampling)"
docker run --rm -v "$PWD/missing-component.yaml:/etc/otelcol/config.yaml:ro" "$IMG" validate --config=/etc/otelcol/config.yaml 2>&1 | tail -3

echo; echo "== run it and send a span"
docker rm -f otelcol-custom-smoke >/dev/null 2>&1
docker run -d --name otelcol-custom-smoke -p 14318:4318 -v "$PWD/config.yaml:/etc/otelcol/config.yaml:ro" "$IMG" >/dev/null
sleep 3
../scripts/send-test-span.sh custom-build http://localhost:14318 | tail -3
docker logs otelcol-custom-smoke 2>&1 | tail -3
docker rm -f otelcol-custom-smoke >/dev/null
