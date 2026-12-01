# 03 · The Collector Configuration Model: Components, Pipelines, and Providers

Every Collector config is one YAML document with the same few rules.

| Section | Job | Examples |
|---------|-----|----------|
| `receivers` | take data in | `otlp`, `prometheus`, `filelog`, `hostmetrics` |
| `processors` | transform, filter, enrich, batch | `batch`, `memory_limiter`, `k8s_attributes`, `tail_sampling` |
| `exporters` | send data out | `otlp`, `otlphttp`, `debug` |
| `connectors` | an exporter in one pipeline and a receiver in another | `spanmetrics`, `forward`, `routing` |
| `extensions` | capabilities beside the pipelines | `health_check`, `zpages`, `file_storage`, auth |
| `service` | wires them together | |

## Components are off until `service` enables them

```bash
./03-configuration-model/unused-demo.sh        # a defined-but-unused exporter prints nothing (and doesn't error)
```

[`unused-component.yaml`](unused-component.yaml) defines `debug/never-used` but no pipeline references it. Pipelines are `traces`, `metrics`, `logs`; a component must support the pipeline's signal.

## Naming: `type` and `type/name`

[`fanout.yaml`](fanout.yaml): two `debug` exporters (`debug/detailed`, `debug/basic`) and a pipeline listing both: every span goes to both (the same shape as fanning out to two backends).
Each identifier must be unique.

## Pipelines in detail

- **Processor order matters** (`memory_limiter` first, `batch` last: guide 07). A component may appear in several pipelines; each gets its own instance.
- **Connectors bridge pipelines**: [`connector-spanmetrics.yaml`](connector-spanmetrics.yaml) lists `spanmetrics` as an exporter of `traces` and a receiver of `metrics`.

```bash
./scripts/run.sh 03-configuration-model/connector-spanmetrics.yaml --profile apps
./scripts/collector-logs.sh "traces.span.metrics|calls"
```

## Environment variables

`${env:NAME}` and `${env:NAME:-default}` anywhere a value is expected; `$$` for a literal dollar sign. Secrets arrive as variables, so the file can be committed.

```bash
DEPLOY_ENV=staging ./scripts/run.sh 03-configuration-model/env-vars.yaml --profile apps
./scripts/collector-logs.sh "deployment.environment.name"
```

## Config sources and merging

`--config` accepts a path or a `scheme:value` URI (`file`, `env`, `yaml`, `http`, `https`). **Several `--config` options are merged**: maps merge key by key, **lists replace**, and each file may be partial but the result must be complete.

```bash
./03-configuration-model/merge-demo.sh
./scripts/run.sh 03-configuration-model/base.yaml --override 03-configuration-model/env/dev.yaml --profile apps
```

[`base.yaml`](base.yaml) + [`env/dev.yaml`](env/dev.yaml) (just a verbosity change) or [`env/prod.yaml`](env/prod.yaml) (a real exporter swapped into the pipelines, with the exporters lists restated because lists replace).
Other providers: `--config=env:MY_CONFIG_IN_AN_ENVVAR`, `--config="yaml:exporters::debug::verbosity: normal"`, `exporters: ${file:exporters.yaml}` inside a file. The `http`/`https` providers make the Collector's behavior depend on that server: use them deliberately.

## Validate

```bash
./02-collector-docker-compose/validate.sh
./scripts/validate-collector-configs.sh        # every runnable config, plus the merged combinations
```

`validate` catches unknown components, bad syntax, and pipelines that reference something undefined. It doesn't prove a backend is reachable.

## Security default to know

Receivers bind to `localhost` by default: safe, but unreachable from other containers until you set an endpoint like `0.0.0.0:4317`. When you open an endpoint, add TLS and authentication (guide 13) and restrict access.
(Guide 15 has a broken config that shows this.)

## Layout for real projects

```text
collector/  base.yaml   env/dev.yaml   env/prod.yaml
```

Run with `--config=file:base.yaml --config=file:env/prod.yaml`: reviewers see exactly what changes per environment.

## Clean up

```bash
./scripts/cleanup.sh
```
