# 06 · Instrument Apps Without Code Changes: Java, Python, and Node.js

A zero-code agent attaches at startup and patches common libraries (HTTP servers and clients, database drivers, messaging) to produce traces, metrics, and logs, with the standard `OTEL_*` variables plus a few language-specific ones.
The lab's two apps have **no OpenTelemetry code at all**: [`apps/python-app/app.py`](../apps/python-app/app.py) and [`apps/node-app/app.js`](../apps/node-app/app.js).

```bash
./06-zero-code-instrumentation/verify.sh               # one request: spans from both services, one trace ID
./06-zero-code-instrumentation/compare-plain.sh        # the same apps with no agent: nothing arrives
```

## Python

[`apps/python-app/Dockerfile`](../apps/python-app/Dockerfile) (the `instrumented` target) installs `opentelemetry-distro` and `opentelemetry-exporter-otlp`, then `opentelemetry-bootstrap -a install`, which scans installed packages and installs the matching instrumentation
(run `opentelemetry-bootstrap` with no arguments to see its recommendations first). Start through `opentelemetry-instrument`; [`compose.yaml`](../compose.yaml) does it with `command: ["opentelemetry-instrument", "python", "app.py"]`.
Servers: `opentelemetry-instrument gunicorn app:app`. **Log export is opt-in in Python** (`OTEL_PYTHON_LOGGING_AUTO_INSTRUMENTATION_ENABLED=true`, set in the lab). When setting variables inline in a shell, keep them on the same logical command line (trailing backslashes) as `opentelemetry-instrument`.

## Node.js

The `instrumented` target adds `@opentelemetry/api` and `@opentelemetry/auto-instrumentations-node`; the agent loads before the app via
`NODE_OPTIONS="--require @opentelemetry/auto-instrumentations-node/register"`. `OTEL_NODE_RESOURCE_DETECTORS` limits resource detectors, `OTEL_NODE_ENABLED_INSTRUMENTATIONS` limits instrumentations, and keep `OTEL_LOG_LEVEL` at `info` in
production (debug hurts performance). ES-module apps may need an extra loader option.

## Java

[`Dockerfile.java.example`](Dockerfile.java.example) attaches the agent with `JAVA_TOOL_OPTIONS="-javaagent:..."` so the entrypoint doesn't change; **pin the agent version** in the URL. Configure with system properties, environment variables, or a properties file
([`java-agent.properties.example`](java-agent.properties.example)). `OTEL_JAVAAGENT_DEBUG=true` debugs the agent (very verbose). The Java agent also supports declarative YAML (guide 05).

## .NET, Go, and others

.NET has a zero-code agent configured the same way. Go uses an eBPF-based agent that runs as a privileged sidecar and needs the target executable path, mostly used through the Operator (guide 11).

## What you get, and what you don't

Spans for incoming and outgoing HTTP, database calls, common messaging libraries, and runtime metrics in some languages. **Not** business-level spans ("calculate discount"): add a few manual spans or attributes with the API where the detail pays off.

## Production notes

Pin agent and distro versions and update deliberately; set `service.name`, `service.version`, and `deployment.environment.name` on every service (dashboards depend on them); start with a sampling ratio (guide 08);
on Kubernetes use the Operator to inject by annotation instead of editing Dockerfiles (guide 11).

## Clean up

```bash
./scripts/cleanup.sh
```
