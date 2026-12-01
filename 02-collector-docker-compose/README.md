# 02 · Run an OpenTelemetry Collector with Docker Compose

A Collector, one YAML file, nothing configured in a UI. Needs Docker with Compose and `curl`.

## Choose an image

`otel/opentelemetry-collector` (core: a small set of components), `otel/opentelemetry-collector-contrib` (the large community set), `otel/opentelemetry-collector-k8s` (what cluster monitoring needs). Components used later
(`filelog`, `tail_sampling`) aren't in core, so the lab uses **contrib**. The version `0.163.0` in these files is an **example**: pin a release you've tested (`OTEL_VERSION` in `.env`).

## The config

[`otel-collector-config.yaml`](otel-collector-config.yaml): `receivers` (OTLP on 4317/4318), `processors` (`batch`), `exporters` (`debug` prints to the Collector's log), `extensions` (`health_check`), and `service`, which **switches things on**:
defining a component does nothing until a pipeline lists it. Endpoints use `0.0.0.0` so the container is reachable; the Collector's default is `localhost`.

## Validate, run, check health

```bash
./02-collector-docker-compose/validate.sh            # catches unknown components and miswired pipelines; run it in CI too

./scripts/run.sh 02-collector-docker-compose/otel-collector-config.yaml     # the repo-root lab
# or the guide's standalone version:  cd 02-collector-docker-compose && docker compose up -d

curl -s localhost:13133                              # health status
./scripts/collector-logs.sh                          # starting pipelines, listening on 4317 and 4318
```

## Send test telemetry

```bash
./scripts/send-test-span.sh hello                    # one OTLP/HTTP span with plain curl: a 200 and {} means accepted
./scripts/collector-logs.sh hello                    # the debug exporter prints the span, its resource (service.name: demo), and timing
./scripts/send-test-log.sh
```

You have a working pipeline. Now add real traffic from the demo app:

```bash
./scripts/run.sh 02-collector-docker-compose/otel-collector-config.yaml --profile apps
./scripts/collector-logs.sh "service.name"
```

## Change the config and reload

The Collector reads its file at startup: edit, then `./scripts/run.sh ...` again (or `docker compose restart otel-collector` in the standalone version).
Other ports you may meet: 55679 (`zpages`), 8889 (a Prometheus exporter). Later guides replace `debug` with real exporters in the same file.

## Clean up

```bash
./scripts/cleanup.sh
```
