# 01 · OpenTelemetry Explained: SDKs, OTLP, and the Collector

Conceptual guide. The map to carry through the series:

| Piece | What it is | Where it runs | In this repo |
|-------|-----------|---------------|--------------|
| **API / SDK** | what instrumentation calls / the implementation (sampling, batching, exporting) | in your app | `apps/` (configured with `OTEL_*` variables, guides 04 to 06) |
| **Instrumentation** | code that creates telemetry for libraries | in your app (libraries or a zero-code agent) | the agents attached in `compose.yaml` |
| **OTLP** | the wire protocol, gRPC (4317) or HTTP (4318) | between components | every guide |
| **Collector** | receives, processes, exports telemetry | beside apps, per node, or as a gateway | `compose.yaml`, configs per guide |
| **Semantic conventions** | standard attribute names (`http.request.method`) | everywhere | visible in the debug output |

## Three layers of configuration (all text, all in Git)

1. **The SDK**: `OTEL_*` environment variables, or a declarative YAML file via `OTEL_CONFIG_FILE` (guides 04, 05).
2. **The Collector**: one YAML file (guides 02, 03, 07, 08, 12, 13).
3. **Platform glue**: Compose files, Helm values, Operator resources (guides 09 to 11).

## See the data flow

```text
App + SDK ──OTLP──▶ Collector (receivers → processors → exporters) ──▶ Backends
```

Run the whole thing and watch it:

```bash
./scripts/run.sh 02-collector-docker-compose/otel-collector-config.yaml --profile apps
./scripts/collector-logs.sh "service.name|Name  *:"      # the Collector's debug exporter printing spans from checkout and inventory
```

`checkout` (Python) calls `inventory` (Node); neither has any OpenTelemetry code. Their spans, metrics, and logs arrive over OTLP, and trace context flows across the HTTP call, so you'll see one trace spanning both services.

## Signals

**Traces** (where did the time go?), **metrics** (how is the system trending?), **logs** (with correlation to the span that produced them). Each has its own pipeline in the Collector and its own provider in an SDK.

## Stability: read before you adopt

OTLP and the tracing and metrics APIs are stable; Collector components have their own stability levels (many contrib components are beta or alpha); declarative SDK configuration reached a stable schema in 2026
but SDK support is uneven (guide 05). Pin versions, and check the [OpenTelemetry documentation](https://opentelemetry.io/docs/) for the ones you install.

## Suggested path

Run a Collector (02) → learn its config model (03) → configure SDKs (04, 05) → zero-code instrumentation (06) → production-ready Collector (07) → sampling (08) → deployment patterns (09) → Kubernetes with Helm (10) or the Operator (11)
→ logs and infrastructure metrics (12) → backends and security (13) → custom builds (14) → troubleshooting (15).
