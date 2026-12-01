# OpenTelemetry Course: Example Repository

Hands-on examples for the **OpenTelemetry** course at **https://rackmint.com/learn/opentelemetry/**.

The course covers OpenTelemetry, the vendor-neutral standard for traces, metrics, and logs, configured as code: the Collector's YAML, SDK environment variables and declarative files, zero-code instrumentation, resilience and sampling,
deployment patterns, Kubernetes with Helm and the Operator, logs and infrastructure metrics, backends and security, custom Collector builds, and troubleshooting. This repository is a **working lab**: one Docker Compose project with a Collector
whose config you swap per guide, a small instrumented demo app, optional backends, and Kubernetes folders for the Helm and Operator guides. Read the guide first; use this repo to follow along.

## What's inside

| Folder | Course guide | What you'll run |
|--------|--------------|-----------------|
| [`01-big-picture`](01-big-picture) | OpenTelemetry Explained: SDKs, OTLP, and the Collector | The data flow, end to end |
| [`02-collector-docker-compose`](02-collector-docker-compose) | Run an OpenTelemetry Collector with Docker Compose | A Collector, `validate`, test spans with `curl` |
| [`03-configuration-model`](03-configuration-model) | The Collector Configuration Model | Components, naming, connectors, env vars, merging files |
| [`04-sdk-env-vars`](04-sdk-env-vars) | Configure SDKs with OTEL_* Environment Variables | Sampling experiment, the protocol/port mismatch |
| [`05-declarative-sdk-config`](05-declarative-sdk-config) | Configure SDKs with a Declarative YAML File | The files and delivery examples (no runnable demo for Python/Node) |
| [`06-zero-code-instrumentation`](06-zero-code-instrumentation) | Instrument Apps Without Code Changes | Python and Node agents, one trace across both |
| [`07-resilience`](07-resilience) | Make the Collector Production-Ready | `memory_limiter`, persistent queue outage test, redaction |
| [`08-sampling`](08-sampling) | Control Costs with Sampling | Head sampling, tail sampling, two-tier topology, spanmetrics first |
| [`09-deployment-patterns`](09-deployment-patterns) | Collector Deployment Patterns | Agent → gateway in Compose; the Kubernetes configs |
| [`10-helm`](10-helm) | Deploy the Collector on Kubernetes with Helm | Values for agent, cluster, and gateway collectors |
| [`11-operator`](11-operator) | Use the OpenTelemetry Operator | `OpenTelemetryCollector`, `Instrumentation`, injection by annotation |
| [`12-logs-and-infra-metrics`](12-logs-and-infra-metrics) | Collect Logs and Infrastructure Metrics | `filelog`, `hostmetrics`, Prometheus scraping, `spanmetrics` |
| [`13-backends-and-security`](13-backends-and-security) | Send Telemetry to Backends and Secure the Pipeline | Tempo, Loki, Prometheus, Grafana; TLS, mTLS, token auth |
| [`14-custom-collector-ocb`](14-custom-collector-ocb) | Build a Custom Collector with the Collector Builder | A manifest, Dockerfile, build and smoke test |
| [`15-troubleshooting`](15-troubleshooting) | Troubleshoot the Collector and SDKs | Seven failures to break on purpose, a triage script |
| [`apps`](apps) · [`backends`](backends) · [`scripts`](scripts) | (all) | The demo app, backend configs, helper scripts |

## Prerequisites

- [Docker](https://docs.docker.com/get-docker/) with Compose, and `curl`. Guides with backends (07's outage test, 13) want a few GB of free memory.
- Guides 10 and 11 also need [kind](https://kind.sigs.k8s.io/), `kubectl`, and `helm`. Guide 13's TLS demo needs `openssl`.
- No Go installation is needed: guide 14 builds inside Docker.

## Quick start

```bash
git clone https://github.com/<your-org>/opentelemetry-course.git
cd opentelemetry-course

./scripts/run.sh 02-collector-docker-compose/otel-collector-config.yaml --profile apps
./scripts/collector-logs.sh "service.name"        # spans, metrics, and logs from the demo app
./scripts/send-test-span.sh hello                 # or send your own with plain curl
```

`run.sh` takes any Collector config in the repo (paths relative to the root), merges an optional `--override` file, and adds profiles (`apps`, `backends`). Then work through the guides in order using each folder's README.

## The lab

```text
compose.yaml           the Collector (config chosen per guide) + optional profiles:
                         apps:      checkout (Python) → inventory (Node), zero-code instrumented, plus a load generator
                         backends:  Tempo, Loki, Prometheus (OTLP receiver on), Grafana
apps/                  the two demo services: NO OpenTelemetry code in them (plain and instrumented image targets)
scripts/               run.sh, collector-logs.sh, funnel.sh (the Collector's own metrics), send-test-*.sh, validate*.sh, cleanup.sh
```

## Good to know

- **Versions are examples.** The Collector version `0.163.0` (from the guides) and the unpinned `latest` tags for Tempo, Loki, Prometheus, and Grafana are for the lab; I haven't verified them here. Pin what you have tested (`OTEL_VERSION` in `.env`).
- **Component stability varies.** Many contrib components are beta or alpha, and option and metric names change between releases: check each component's README and the [OpenTelemetry documentation](https://opentelemetry.io/docs/) for your version.
- **Local-only choices.** The Collector runs as root in the lab (so `file_storage` can write its volume), the backends have no authentication, and Grafana allows anonymous admin. Don't copy those into production.
- **Declarative SDK configuration** (guide 05) is stable as a schema but SDK support is uneven: Python and Node.js, the lab's languages, are still in development, so that guide has no runnable demo.
- **Validate before you run:** `./scripts/validate-collector-configs.sh` runs `otelcol validate` on every runnable config (and the merged combinations); `./scripts/validate.sh` checks YAML and shell syntax only.

## Cleaning up

```bash
./scripts/cleanup.sh               # stop every Compose lab and delete volumes
./scripts/cleanup.sh --cluster     # ...and the kind cluster from guides 10 and 11
```

## Repository layout

```text
.
├── compose.yaml, .env.example, configs/noop.yaml
├── apps/{python-app,node-app}   backends/{tempo.yaml,prometheus.yml,grafana/}
├── 01-… to 15-…                 one folder per guide (README, configs, scripts)
└── scripts/
```

## Feedback

Found a mistake or something that doesn't work? Open an issue or pull request, or send feedback
through the course at https://rackmint.com/learn/opentelemetry/.

## License

[MIT](LICENSE)
