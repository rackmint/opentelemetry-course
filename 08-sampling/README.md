# 08 · Control Costs with Sampling: SDK and Collector Configuration

Keeping every trace gets expensive and most are routine. Sampling keeps a representative or interesting subset, decided in the SDK when a trace starts (**head**) or in the Collector once it's complete (**tail**).

## Head sampling in the SDK

Cheap and needs no extra infrastructure, but it can't know whether a request will fail or be slow. Two variables:

```bash
OTEL_TRACES_SAMPLER=parentbased_traceidratio
OTEL_TRACES_SAMPLER_ARG=0.1
./04-sdk-env-vars/sampler-experiment.sh        # span counts: everything vs 10%
```

Samplers: `always_on`, `always_off`, `traceidratio`, `parentbased_always_on` (default), `parentbased_always_off`, `parentbased_traceidratio`. **Use the `parentbased_` variants**: they follow the caller's decision, so a trace is kept or dropped
whole across services. A plain `traceidratio` in each service makes independent decisions and produces broken traces. In declarative config: see [`05-declarative-sdk-config/otel-config-multi-exporter.yaml`](../05-declarative-sdk-config/otel-config-multi-exporter.yaml) (`trace_id_ratio_based`).

## Tail sampling in the Collector

```bash
./scripts/run.sh 08-sampling/tail-sampling.yaml --profile apps
./scripts/collector-logs.sh -f                     # errors and slow traces survive; the rest are thinned to 5%
```

[`tail-sampling.yaml`](tail-sampling.yaml): `decision_wait` (must exceed your slowest trace or you decide on fragments), `num_traces` (≈ arrival rate × `decision_wait`, plus headroom), and `policies`: a trace is kept if **any** policy says so
(`status_code` ERROR, `latency` over 2000 ms, `probabilistic` 5%). Other types: `string_attribute`, `numeric_attribute`, `always_sample`, `and`, `composite`. `tail_sampling` is contrib, and its option names evolve: check its README.
The lab apps emit errors (`/error`) and slow calls (`/slow`) on purpose.

## The catch: one trace must reach one Collector

Tail sampling only works if **all spans of a trace arrive at the same instance**. Behind a plain load balancer spans scatter and decisions are made on fragments. The standard answer is two tiers:
tier 1 ([`tier1.yaml`](tier1.yaml)) uses the `loadbalancing` exporter to route by trace ID; tier 2 ([`tier2.yaml`](tier2.yaml)) runs `tail_sampling`.

```bash
./08-sampling/tiers-demo.sh        # apps -> lb -> 2 samplers; reports whether any trace was split across replicas (want 0)
```

[`compose.tiers.yaml`](compose.tiers.yaml): the DNS resolver uses the service name (all replicas); in Kubernetes use a **headless Service**. When replicas scale, routing shifts and a few in-flight traces may be decided on incomplete data.
Separate layers also isolate failures: a sampling problem doesn't block ingestion.

## Combining head and tail

A modest head sampler (say 50%) cuts volume at the source for very high-traffic services; tail sampling guarantees errors and slow requests survive. Careful: **anything dropped at the head can't be recovered by the tail.**
If you must keep every error, don't head-sample those services aggressively.

## Metrics survive sampling if you derive them first

```bash
./scripts/run.sh 08-sampling/spanmetrics-before-sampling.yaml --profile apps
./scripts/collector-logs.sh "traces.span.metrics"
```

[`spanmetrics-before-sampling.yaml`](spanmetrics-before-sampling.yaml): `traces/all` feeds the `spanmetrics` connector and the sampler (through a `forward` connector), so request counts and latency histograms reflect **all** traffic while only the sampled set continues.
Every dimension multiplies time series: add only attributes with small, bounded values (never user IDs or URLs with identifiers).

## Choosing

| Goal | Approach |
|------|----------|
| cut cost simply, no new infrastructure | head sampling with `parentbased_traceidratio` |
| keep all errors and slow requests | tail sampling in a two-tier Collector |
| keep accurate rates and percentiles | `spanmetrics` before sampling |
| few services, low volume | no sampling; revisit when cost matters |

## Verify

Compare spans in and out with the Collector's own metrics (`./scripts/funnel.sh`); search for a known failed request and confirm its **whole** trace is present; watch tier-2 memory (it holds traces for `decision_wait`: lower `num_traces` or add replicas, keep `memory_limiter` in front).

## Clean up

```bash
./scripts/cleanup.sh
```
