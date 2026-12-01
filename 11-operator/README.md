# 11 · Use the OpenTelemetry Operator for Collectors and Auto-Instrumentation

The Operator manages **Collectors** (an `OpenTelemetryCollector` object) and **auto-instrumentation** (an `Instrumentation` object plus pod annotations that tell it to inject an agent). App teams get telemetry by adding an annotation, not by editing Dockerfiles.
Needs the kind cluster from guide 10 (`./10-helm/create-cluster.sh`).

```bash
./11-operator/build-and-load.sh                                     # PLAIN images (no OpenTelemetry in them) into kind
OPERATOR_CHART_VERSION=<version> ./11-operator/install-operator.sh  # pin the chart version
./11-operator/apply.sh                                              # Collector + Instrumentation first, apps last
./11-operator/verify.sh                                             # init containers, injected env, spans in the Collector
```

## Install

The Operator's admission webhooks need TLS certificates: cert-manager is the usual route; [`values-operator.yaml`](values-operator.yaml) lets Helm generate a self-signed one instead
(`admissionWebhooks.autoGenerateCert`). With cert-manager already present, leave the certificate settings at their defaults or set `certManager.issuerRef`.

## Declare a Collector

[`collector.yaml`](collector.yaml): `mode` is `deployment`, `daemonset`, `statefulset`, or `sidecar` (the patterns from guide 09); `config` is the Collector YAML you already know. The Operator creates the workload and a Service named `<name>-collector`.
The CRD's API version has changed across releases: check `kubectl get crd opentelemetrycollectors.opentelemetry.io`.

## Declare instrumentation settings

[`instrumentation.yaml`](instrumentation.yaml) holds the SDK settings injected into annotated pods:

- **`exporter.endpoint`** defaults to `http://localhost:4317` if omitted, which usually delivers nothing: always set it. Across namespaces use `<service>.<namespace>.svc.cluster.local`.
- Documented examples use `4318` (HTTP) for .NET, Go, Java, and Python, and `4317` (gRPC) for Node.js: match the port to the protocol (this file overrides Node.js under `spec.nodejs.env`).
- Language-specific variables go under `spec.<language>.env`.
- **Create the `Instrumentation` before the application.** The agent is injected when a pod is created.

```bash
./11-operator/order-demo.sh          # app first: no init container; Instrumentation then restart: injected
```

## Opt workloads in with annotations

[`apps.yaml`](apps.yaml) annotates the **pod template** of each Deployment (`inject-python`, `inject-nodejs`). [`annotations-reference.yaml`](annotations-reference.yaml) lists every language, the value forms (`"true"`, a name, `ns/name`, `"false"`),
namespace-level opt-in, `container-names` (**only the first container is instrumented by default**), `resource.opentelemetry.io/*` attributes, `inject-sdk`, and the Go caveats (feature gate, target-exe annotation, a **privileged** sidecar: review the security implications).
A single container can't have more than one language injected.

## Troubleshooting

```bash
./11-operator/troubleshoot.sh        # Instrumentation present? Operator errors? created before the app? annotation on the pod template? endpoint right?
```

## When to prefer the Operator

When many teams deploy to the cluster and you want telemetry opt-in by annotation with centrally owned settings. Use the plain Helm chart (guide 10) when you only need a Collector and handle SDK config in each app's manifests.
They can coexist, but **don't manage the same Collector with both**.

## Clean up

```bash
kubectl delete -f 11-operator/apps.yaml -f 11-operator/instrumentation.yaml -f 11-operator/collector.yaml
helm uninstall my-opentelemetry-operator -n opentelemetry-operator-system
```
