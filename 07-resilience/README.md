# 07 · Make the Collector Production-Ready: Memory Limits, Batching, and Retries

A Collector that works on a laptop can fall over in production: a spike exhausts memory, a backend outage drops data, a restart loses everything in flight. The fixes are all configuration.

## The baseline pipeline

[`baseline.yaml`](baseline.yaml): `processors: [memory_limiter, batch]`: **order matters**. `memory_limiter` goes **first** so backpressure reaches the receivers before anything else consumes memory; `batch` goes **last**, after filtering and enrichment.

| Setting | Meaning |
|---------|---------|
| `memory_limiter.check_interval` | how often memory is measured; `1s` recommended, the default `0s` disables the periodic check |
| `limit_mib` / `spike_limit_mib` | hard limit for heap (the process uses somewhat more); soft limit = limit - spike (spike defaults to 20%) |
| `limit_percentage` / `spike_limit_percentage` | the same as a share of available memory (Linux cgroups): suits containers; `limit_mib` wins if also set |
| `batch.timeout` / `send_batch_size` | latency vs throughput |
| `sending_queue.queue_size` (default 1000) | buffers batches while the backend is slow or down |
| `retry_on_failure.max_elapsed_time` (default 300s) | after this the data is **dropped** |

```bash
./07-resilience/memory-limiter-demo.sh     # a tight limiter refuses data (backpressure) instead of being OOM-killed
```

Above the soft limit the processor refuses data by returning an error to the previous component (well-behaved senders retry or slow down); above the hard limit it also forces garbage collection.

## Persistent queue: survive restarts

By default the queue is in memory, so a crash loses what was queued. [`persistent-queue.yaml`](persistent-queue.yaml) adds `file_storage`: define the extension, reference it in the exporter (`sending_queue.storage`), enable it under `service.extensions`. Mount a persistent volume at that directory (a PVC for a StatefulSet).

```bash
./07-resilience/outage-demo.sh                                         # stop the backend, restart the Collector, start the backend: nothing lost
./07-resilience/outage-demo.sh 07-resilience/baseline.yaml             # the in-memory queue: the restart empties it
```

Data can still be lost if the disk fills or fails, or the backend stays down past `max_elapsed_time`: monitor disk usage and queue size (`./scripts/funnel.sh`).

## Edit, redact, and drop at the edge

[`redaction.yaml`](redaction.yaml): `resource` (producer attributes), `attributes` (delete or hash sensitive values), `filter` (drop `/healthz` noise, in OTTL), `transform` (set an attribute conditionally).

```bash
./07-resilience/redaction-demo.sh
```

OTTL is powerful, so test statements with the `debug` exporter on a copy of your data before enabling in production, and check the processor README for your version (syntax and contexts change). These processors are in the contrib distribution.

## Protect the Collector itself

Kubernetes resource requests and limits (with `memory_limiter` below the limit); `health_check` for liveness/readiness; monitor the Collector's own metrics on port 8888 (`otelcol_exporter_queue_size` near capacity, send failures, refused data);
more than one replica behind a Service for gateways, each sized for the burst you expect.

## Checklist

`memory_limiter` first, `batch` last · network exporters have a queue and retry sized for your outage tolerance · a persistent queue where loss is unacceptable · sensitive attributes deleted or hashed at the edge · health checks, resource limits, and Collector metrics in place.

## Clean up

```bash
./scripts/cleanup.sh
```
