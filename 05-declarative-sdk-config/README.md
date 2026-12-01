# 05 · Configure SDKs with a Declarative YAML File

Env vars get unwieldy with multiple exporters, custom processors, or sampling rules. **Declarative configuration** replaces them with one YAML file describing the whole SDK: resource, propagators, and the tracer, meter, and logger providers.
The schema reached a stable release in 2026, but **SDK support is uneven**, so read the status below first.

> **No runnable demo here.** The lab's apps are Python and Node.js, whose declarative support is still in development. This folder gives you the files to adapt for an SDK that supports it (Java, for example),
> plus delivery examples. For the lab, guide 04's environment variables are the right tool.

```bash
export OTEL_CONFIG_FILE=/etc/otel/otel-config.yaml        # an SDK that supports it builds itself from the file; other OTEL_* vars are then ignored unless the file references them
```

## The files

- [`otel-config.yaml`](otel-config.yaml): the complete example. `resource` (with detectors), `propagator`, `tracer_provider` (sampler + batch processor + `otlp_http` exporter), `meter_provider` (a `periodic` reader), `logger_provider`.
  Swap `otlp_http` for `otlp_grpc` (and the endpoint to `:4317`) to change protocols. Use the `file_format` your SDK documents; `/development` properties are experimental.
- [`otel-config-multi-exporter.yaml`](otel-config-multi-exporter.yaml): what env vars can't express well: the same spans to a Collector in batches *and* to the console, with tuned batch settings and a ratio sampler.

## Environment variable substitution

Inside the file, `${VAR}` reads an environment variable and `${VAR:-default}` supplies a default. Variables are otherwise ignored, which is the point: nothing changes behavior unless the file asks for it.
The same file works in development (defaults) and production (the platform sets the variables).

## Which languages support it

The spec and schema are stable; implementations are not equally ready: **available**: C++, Go, Java, JavaScript, PHP (the Java agent documents its own setup); **in development**: .NET and Python. Documentation still calls cross-implementation support experimental.
The Collector uses the Go implementation for its own internal telemetry. If your language isn't ready, keep using environment variables: the two models are intentionally compatible.

| Use environment variables when | Use a declarative file when |
|-------------------------------|-----------------------------|
| you set a few options per service | you need multiple exporters or processors |
| your platform already injects the environment (Operator, Helm) | you want the whole SDK setup reviewed in one file |
| your language's declarative support is missing | you want one config format across languages |

A sensible hybrid: mount a shared file from a ConfigMap and let environment variables supply per-environment values through `${...}`.

## Delivering the file

[`compose-example.yaml`](compose-example.yaml) and [`kubernetes-example.yaml`](kubernetes-example.yaml) (ConfigMap + mount + `OTEL_CONFIG_FILE`).

## Gotchas

- A mistake in the file can stop the SDK starting its providers: test in pre-production and watch startup logs (`OTEL_LOG_LEVEL=debug` temporarily).
- No secrets in the file: `${VAR}` from a Secret.
- Dynamic reconfiguration at runtime isn't part of the spec yet: changing the file needs a restart.
- Some individual environment variables are planned for deprecation (deprecated is not removed).

Reference: the [declarative configuration documentation](https://opentelemetry.io/docs/languages/sdk-configuration/declarative-configuration/).
