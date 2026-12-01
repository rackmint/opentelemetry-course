# 12 · Collect Logs and Infrastructure Metrics with Receivers

SDK-instrumented apps push their own telemetry; much of what you need to observe doesn't: log files, host resources, the kubelet, services that already expose Prometheus metrics. The Collector **pulls** these in through receivers.
All of these are in the contrib and Kubernetes distributions. **Option names change between releases: check each receiver's README for your version.**

```bash
./12-logs-and-infra-metrics/filelog-demo.sh
./12-logs-and-infra-metrics/infra-demo.sh
```

## Log files: `filelog`

[`filelog.yaml`](filelog.yaml) tails [`sample-logs/app.log`](sample-logs/app.log) (JSON lines) and [`sample-logs/multiline.log`](sample-logs/multiline.log) (stack traces).
**Operators** form a parsing pipeline per entry: `json_parser` (with `timestamp` and `severity` parsed from fields), `regex_parser`, `move`, `add`, `remove`, and `recombine` (joins a multi-line stack trace into one record).
`storage: file_storage` remembers the read position, so restarts don't re-read or skip. On Kubernetes container logs live under `/var/log/pods/*/*/*.log`: the Helm `logsCollection` preset configures the receiver, mounts the host path, and parses the runtime format for you.

## Host metrics: `hostmetrics`

[`hostmetrics.yaml`](hostmetrics.yaml): `cpu`, `memory`, `load`, `disk`, `filesystem`, `network`, `paging`. Run it in an **agent on each host**. In a container it reports the container's view unless you mount the host filesystem and set `root_path`.
Add `resourcedetection` to label metrics with host, cloud, or Kubernetes details.

## Kubernetes metrics

- **Node and pod usage**: `kubeletstats` as a DaemonSet ([`kubernetes/kubeletstats-config.yaml`](kubernetes/kubeletstats-config.yaml)); node name via the downward API; `insecure_skip_verify` is common because kubelet certs are often self-signed; needs permission to read `nodes/stats`.
- **Cluster state and events**: `k8s_cluster` and `k8sobjects` ([`kubernetes/cluster-config.yaml`](kubernetes/cluster-config.yaml)), **once per cluster** in a single-replica Deployment or you collect duplicates. Helm presets: `clusterMetrics`, `kubernetesEvents`.

## Scrape Prometheus endpoints

[`prometheus-scrape.yaml`](prometheus-scrape.yaml): a standard scrape config inside the receiver. Two gotchas: a literal dollar sign in a Prometheus regex or replacement must be `$$`; several replicas scraping the same targets produce **duplicates** (the Operator's Target Allocator shards targets, or run one scraper replica).

## Many receivers, one pipeline

[`all-sources.yaml`](all-sources.yaml). Receivers feed pipelines of the same signal type; split into `metrics/infra` and `metrics/apps` to apply different processors.

## Metrics from traces: `spanmetrics`

[`spanmetrics.yaml`](spanmetrics.yaml): a connector (exporter in the traces pipeline, receiver in the metrics pipeline) deriving request counts, error counts, and latency histograms. Every dimension multiplies time series: only attributes with small, bounded values
(never user IDs or URLs with identifiers). Put it **before** any sampling so the numbers reflect all traffic (guide 08).

## Verify

Add the `debug` exporter with `verbosity: detailed` to a copy of the pipeline and run in the foreground. You should see log records with parsed severity, or metrics such as `system.cpu.time`, `k8s.pod.cpu.usage`, `traces.span.metrics.calls` (naming can differ by version).
If nothing appears: file permissions for `filelog`, the node-name variable for `kubeletstats`, and that every receiver is listed in a pipeline.

## Clean up

```bash
./scripts/cleanup.sh
git checkout 12-logs-and-infra-metrics/sample-logs/app.log      # undo the demo's appended line
```
