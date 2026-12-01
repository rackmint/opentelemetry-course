# 10 · Deploy the Collector on Kubernetes with Helm

The official chart deploys the Collector as a DaemonSet, Deployment, or StatefulSet and generates a sensible default config; you customize it entirely through values files. Needs Docker, kind, `kubectl`, `helm`.

```bash
./10-helm/create-cluster.sh                           # kind cluster "otel-course"
CHART_VERSION=<version> ./10-helm/install.sh          # agent + cluster collector + gateway; pin the chart version
./10-helm/verify.sh
./10-helm/send-test-span.sh                           # a span through the gateway, found in its debug output
```

## Two required settings

- **`mode`**: `daemonset`, `deployment`, or `statefulset`. There is no default.
- **`image.repository`**: the distribution. The Kubernetes one (`otel/opentelemetry-collector-k8s`) has the components the presets need; use contrib for components outside it. The tag `0.163.0` is an **example**: pin one you've tested.

Keep everything in a values file, not `--set` flags, so it's reviewable.

## Which mode for which job

| Mode | Use |
|------|-----|
| `daemonset` | one pod per node: logs, kubelet metrics, host metrics (they only exist on the local node) |
| `deployment` | a scalable gateway |
| `statefulset` | stable storage or identity: a persistent queue, the Target Allocator pattern |
| **once per cluster** | cluster metrics and Kubernetes events: a **single-replica** Deployment, or you get duplicates |

## Presets

[`values-agent.yaml`](values-agent.yaml): `logsCollection`, `hostMetrics`, `kubeletMetrics`, `kubernetesAttributes`. [`values-cluster.yaml`](values-cluster.yaml): `clusterMetrics`, `kubernetesEvents`. Presets are a starting point; for unusual needs configure
the components, RBAC, and volumes yourself. **Caution:** `logsCollection` with `includeCollectorLogs: true` plus the `debug` exporter on the logs pipeline makes the Collector read its own logs in a loop: switch to a real exporter first.

## Override the Collector config

[`values-gateway.yaml`](values-gateway.yaml): `config` is **merged over** the chart's default Collector config. Rules that trip people up:

- **The default exporter is `debug`:** replace it in each pipeline you use.
- **Setting a default component to `null` removes it** (`config.receivers.zipkin: null`): see [`values-otlp-only.yaml`](values-otlp-only.yaml), which also disables unused `ports`.
- **Lists replace, they don't merge:** when you change a pipeline, list **all** its components, including defaults you want to keep.
- [`values-gateway-debug.yaml`](values-gateway-debug.yaml) exports to `debug` so it runs on any cluster without Tempo (the install script uses it).

## Secrets

[`values-secrets.yaml`](values-secrets.yaml): `extraEnvs` from a Secret, referenced as `${env:BACKEND_TOKEN}`. Keep the Secret encrypted in Git (SOPS) or synced from a secret manager.

## Flux

[`flux-helmrelease.yaml`](flux-helmrelease.yaml): the chart as a `HelmRelease`; a values change in Git rolls out through Flux.

## Troubleshooting

`kubectl logs` usually names the unknown component or invalid key: the image doesn't contain a component your config references, or a value is indented under the wrong key. Pod and Service names follow your release name.

## Clean up

```bash
./10-helm/uninstall.sh && kind delete cluster --name otel-course
```
