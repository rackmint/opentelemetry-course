# 15 · Troubleshoot the Collector and SDKs

"I don't see my data" is almost always one of a short list of configuration mistakes. Work from the application outward and **prove each hop before moving on**:

```text
App SDK ──▶ Collector receiver ──▶ processors ──▶ exporter ──▶ Backend
   1              2                    3              4            5
```

```bash
./15-troubleshooting/triage.sh                    # the checklist, in order, against the lab
./15-troubleshooting/break.sh <name>              # reproduce a failure on purpose
```

## Reproduce each failure

| `break.sh` name | Symptom | What it teaches |
|-----------------|---------|-----------------|
| `wrong-name` | `validate` fails: pipeline references an exporter that isn't configured | names must match exactly, `/suffix` included |
| `unknown-component` | `validate` fails: unknown receiver | a typo, or the component isn't in the image you chose (core vs contrib vs k8s) |
| `signal-mismatch` | `validate` fails | a component must support the pipeline's signal |
| `unused-exporter` | runs fine, never exports | **defined but not used** in `service.pipelines` is silently ignored |
| `localhost-bound` | healthy Collector, `accepted` stays at zero | receivers default to `localhost`: unreachable from other containers |
| `filter-drops-everything` | `accepted` rises, nothing printed | a processor dropped it (filter, tail sampler) |
| `protocol-mismatch` | SDK errors, nothing arrives | grpc to 4318 (or http to 4317): pick protocol and port together |

## Step 0: validate the config

```bash
./02-collector-docker-compose/validate.sh        # or: otelcol-contrib validate --config=config.yaml
```

Catches YAML errors, unknown components, bad option names, and pipelines referencing undefined components. Use the binary name matching your distribution (`otelcol`, `otelcol-contrib`, `otelcol-k8s`), with the same image and config as your deployment.

## Step 1: is the SDK sending?

Enable `OTEL_LOG_LEVEL=debug` and a `console` exporter to separate "the app produced nothing" from "it didn't arrive". Usual causes: endpoint/protocol/port mismatch; a wrong path with HTTP (per-signal endpoint variables are used **as given**, so they must include the full path);
`localhost` inside a container (the app's `localhost` is the app); `OTEL_SDK_DISABLED=true` or an exporter set to `none`; no `service.name` (data appears as `unknown_service`); short-lived processes exiting before the batch export (call the SDK's shutdown or flush).

## Step 2: is the receiver reachable?

`curl -i http://collector:4318/v1/traces -H 'Content-Type: application/json' -d '{}'` (HTTP 200 = reachable); for gRPC use `grpcurl` or `nc -zv collector 4317`. If not: bound to `localhost` (set `0.0.0.0:4317`), the Kubernetes Service doesn't expose the port or the pod lacks `containerPort`, or a NetworkPolicy/firewall/mesh blocks it.

## Step 3: is the pipeline wired up?

The most common Collector mistake: **a component defined but not used.** Check names match exactly (suffix included), the signal type matches, extensions are under `service.extensions`, and in Helm values **lists replace** (a partly redefined pipeline may have lost default components).

## Step 4: see the data inside the Collector

Add the `debug` exporter (`verbosity: detailed`) to the pipeline. Spans in the log prove receivers and processors work, so the problem is downstream; nothing means data never arrived or a processor dropped it. Remove it afterward: it logs every item.

## Step 5: use the Collector's own signals

`health_check` (`curl localhost:13133`, also for Kubernetes probes); internal metrics on port 8888 as a funnel (`./scripts/funnel.sh`):

| Metric family | Meaning |
|---------------|---------|
| `otelcol_receiver_accepted_*` | received successfully |
| `otelcol_receiver_refused_*` | rejected, often by `memory_limiter` |
| `otelcol_processor_dropped_*` | dropped by a processor |
| `otelcol_exporter_sent_*` | delivered |
| `otelcol_exporter_send_failed_*` | backend rejected or unreachable |
| `otelcol_exporter_queue_size` / `_capacity` | queue depth against its limit |

Accepted rising with sent flat = the problem is at the exporter; refused = memory limits. Names have shifted between releases: check the internal-telemetry docs for yours. **zPages** (`/debug/tracez`, `/debug/pipelinez`, keep bound to `localhost`, port-forward on a cluster) give a live view.

## Step 6: is the backend accepting it?

`connection refused`/`deadline exceeded`: wrong endpoint, port, or network block. `certificate signed by unknown authority`: add `tls.ca_file` or fix the host name. `401`/`403`: token or header missing or wrong (check the env var in the pod: **an unset `${env:VAR}` becomes empty**).
`415`/parse errors: `otlp` (gRPC) pointed at an HTTP port. `404`: the backend's base path (Loki `/otlp`, Prometheus `/api/v1/otlp`). Prometheus rejecting OTLP: its OTLP receiver flag isn't enabled.

## Auto-instrumentation checks

For the Operator (guide 11): the `Instrumentation` existed **before** the pod, the annotation is on the **pod template**, the pod has the `opentelemetry-auto-instrumentation` init container; restart after creating or changing the resource. For agents:
confirm the flag or variable is actually applied (`-javaagent:`, `opentelemetry-instrument`, `--require`).

## Quick reference

| Symptom | First thing to check |
|---------|----------------------|
| nothing in the Collector logs | SDK endpoint, protocol, port; `localhost` in containers |
| Collector receives data, backend doesn't | exporter in the pipeline; endpoint; auth; protocol |
| Collector fails to start | `validate` output; component missing from the image |
| data appears as `unknown_service` | set `OTEL_SERVICE_NAME` |
| memory growth or restarts | `memory_limiter` first, queue sizes, resource limits |
| partial traces after sampling | one trace must reach one Collector (load-balancing tier) |
| some data missing intermittently | queue full or retry limit reached: `send_failed` and queue metrics |

Fix one hop at a time, keep the `debug` exporter handy, and put the Collector's internal metrics on a dashboard so the next incident starts with evidence.

## Clean up

```bash
./scripts/cleanup.sh
```
