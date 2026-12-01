#!/usr/bin/env bash
# Merging several --config files, and why each part may be partial but the RESULT must be complete. Needs Docker.
set -uo pipefail
cd "$(dirname "$0")/.."
IMAGE="otel/opentelemetry-collector-contrib:${OTEL_VERSION:-0.163.0}"
v() { local args=(); for c in "$@"; do args+=(--config="file:/work/$c"); done
      docker run --rm -e OTLP_ENDPOINT=gw:4317 -v "$PWD:/work:ro" "$IMAGE" validate "${args[@]}" >/tmp/otel-validate.out 2>&1 && echo "valid" || { echo "INVALID"; head -3 /tmp/otel-validate.out | sed 's/^/    /'; }; }

printf '%-34s ' "base.yaml:";                 v 03-configuration-model/base.yaml
printf '%-34s ' "base + env/dev.yaml:";       v 03-configuration-model/base.yaml 03-configuration-model/env/dev.yaml
printf '%-34s ' "base + env/prod.yaml:";      v 03-configuration-model/base.yaml 03-configuration-model/env/prod.yaml
printf '%-34s ' "env/dev.yaml ALONE:";        v 03-configuration-model/env/dev.yaml
echo
echo "The last one fails: an override is only a fragment. Keep a shared base plus a small per-environment override, and run validate in CI for each combination."
echo
echo "Run the dev combination:  ./scripts/run.sh 03-configuration-model/base.yaml --override 03-configuration-model/env/dev.yaml --profile apps"
