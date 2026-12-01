# 04 · Configure SDKs with OTEL_* Environment Variables

The same variables work for Java, Python, Node.js, .NET and more, and fit containers and Kubernetes perfectly. Each SDK implements the specification at its own pace: verify less common variables in your language's docs.
The lab's `checkout` (Python) and `inventory` (Node) services are configured entirely this way: see their `environment:` blocks in [`compose.yaml`](../compose.yaml).

```bash
./scripts/run.sh 02-collector-docker-compose/otel-collector-config.yaml --profile apps
```

## The essentials

[`examples/essentials.env`](examples/essentials.env) has all of them annotated. The core four:

- **`OTEL_SERVICE_NAME`**: sets `service.name`; without it you get `unknown_service`. Takes precedence over `service.name` inside `OTEL_RESOURCE_ATTRIBUTES`.
- **`OTEL_RESOURCE_ATTRIBUTES`**: comma-separated `key=value` pairs (version, environment). **Never put secrets here**: it becomes a label on every piece of telemetry.
- **`OTEL_EXPORTER_OTLP_ENDPOINT`**: where to send (point it at a Collector).
- **`OTEL_EXPORTER_OTLP_PROTOCOL`**: `grpc`, `http/protobuf`, or `http/json`.

## Endpoints and protocols: the port must match

Defaults: `http://localhost:4318` (HTTP), `http://localhost:4317` (gRPC). For HTTP the SDK appends `v1/traces`, `v1/metrics`, `v1/logs` to the base endpoint; a per-signal endpoint
(`OTEL_EXPORTER_OTLP_TRACES_ENDPOINT`) is used **exactly as given**. The classic mistake is a mismatch. Some SDKs default to gRPC, so set the protocol explicitly.

```bash
./04-sdk-env-vars/mismatch-demo.sh          # gRPC to 4318 fails; gRPC to 4317 works
```

## Exporters, options, propagation, sampling

- `OTEL_{TRACES,METRICS,LOGS}_EXPORTER`: `otlp` (default), `console`, `none` (some languages also `prometheus`, `zipkin`).
- OTLP options: `HEADERS`, `TIMEOUT`, `COMPRESSION`, `CERTIFICATE`, `CLIENT_CERTIFICATE`, `CLIENT_KEY`, each with per-signal variants that win. Use `https://` for TLS.
- `OTEL_PROPAGATORS` (default `tracecontext,baggage`): all services on a request path need compatible propagators or traces break at the boundary.
- `OTEL_TRACES_SAMPLER` (default `parentbased_always_on`), `OTEL_TRACES_SAMPLER_ARG`.

```bash
./04-sdk-env-vars/sampler-experiment.sh     # span counts with everything on vs parentbased_traceidratio 0.1
```

## Batching and limits (specification defaults)

| Variable | Default |
|----------|---------|
| `OTEL_BSP_SCHEDULE_DELAY` | 5000 ms |
| `OTEL_BSP_MAX_QUEUE_SIZE` | 2048 |
| `OTEL_BSP_MAX_EXPORT_BATCH_SIZE` | 512 |
| `OTEL_BSP_EXPORT_TIMEOUT` | 30000 ms |
| `OTEL_BLRP_SCHEDULE_DELAY` | 1000 ms |
| `OTEL_METRIC_EXPORT_INTERVAL` | 60000 ms |
| `OTEL_ATTRIBUTE_COUNT_LIMIT` | 128 |
| `OTEL_SPAN_EVENT_COUNT_LIMIT` | 128 |

`BSP` = span batch processor, `BLRP` = log record batch processor. Raise the queue size if spans drop under load; lower the metric interval while testing (the lab uses 10000).
Operational switches: `OTEL_SDK_DISABLED=true` (kill switch), `OTEL_LOG_LEVEL=debug` (the SDK's own diagnostics; verbose, not for production).

## Where the variables live

[`examples/compose-environment.yaml`](examples/compose-environment.yaml) and [`examples/kubernetes-env.yaml`](examples/kubernetes-env.yaml). The Operator (guide 11) can inject these automatically.

## Precedence and gotchas

Configuration in code usually wins over environment variables; per-signal variables win over general ones; a variable your SDK doesn't recognize is **silently ignored**; with an endpoint that has a path (behind a proxy) use the per-signal
variables so nothing is appended. Keep each service's variable list in one reviewed place.

Full lists: the [SDK environment variable specification](https://opentelemetry.io/docs/specs/otel/configuration/sdk-environment-variables/) and [OTLP exporter configuration](https://opentelemetry.io/docs/specs/otel/protocol/exporter/).

## Clean up

```bash
./scripts/cleanup.sh
```
