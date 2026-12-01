# 13 · Send Telemetry to Backends and Secure the Pipeline

Collecting telemetry is half the job; delivering it safely is the other half. The examples use the Grafana stack (Tempo, Loki, Prometheus) from the lab's `backends` profile: lab-only, root, no auth.

```bash
./13-backends-and-security/backends-demo.sh          # traces → Tempo, logs → Loki, metrics → Prometheus; Grafana on http://localhost:3000
./13-backends-and-security/tls-demo.sh               # TLS, then mutual TLS
./13-backends-and-security/auth-demo.sh              # bearer-token authentication
```

## OTLP exporters: gRPC and HTTP

- **`otlp`**: gRPC; endpoint is `host:port` with **no scheme** (usually 4317).
- **`otlphttp`**: HTTP; endpoint is a **URL** (usually 4318) and the exporter appends `/v1/traces`, `/v1/metrics`, `/v1/logs`.

[`backends.yaml`](backends.yaml) routes each signal: Tempo accepts OTLP directly on its receiver ports; **Loki** at `/otlp` (so the final URL is `/otlp/v1/logs`); **Prometheus** at `/api/v1/otlp`, **but only if started with `--web.enable-otlp-receiver`** (the lab's compose does).
Confirm paths in each product's docs for your version. A pipeline may list several exporters to send the same data to more than one place.

## TLS on exporters

[`exporter-tls-auth.yaml.example`](exporter-tls-auth.yaml.example): `ca_file` for a private CA, `cert_file`/`key_file` for mutual TLS. With a public CA omit the `tls` block (system roots are used). `insecure: true` is in-cluster development only; avoid `insecure_skip_verify: true` in production.

## TLS and authentication on receivers

A Collector listening on a network port should require TLS and, if anything you don't control can reach it, authentication.

- [`tls-receiver.yaml`](tls-receiver.yaml) and [`mtls-receiver.yaml`](mtls-receiver.yaml) (`client_ca_file` requires client certificates). Certificates come from `make-certs.sh` (demo only).
- [`auth-receiver.yaml`](auth-receiver.yaml): the `bearertokenauth` extension checks incoming tokens (other server-side authenticators: `basicauth`, `oidc`; availability differs by distribution and version). Header credentials can also be set on an exporter (`headers:`).

## Keep secrets out of config

Never write a token or password literally into a file in Git: `${env:NAME}`, with the variable supplied from a secret store (`INGEST_TOKEN` and `BACKEND_TOKEN` come from [`compose.yaml`](../compose.yaml) here).
On Kubernetes inject from a Secret ([`kubernetes/secret-env.yaml`](kubernetes/secret-env.yaml), fake value) and keep the Secret encrypted in Git (SOPS) or synced from a manager. The `file:` provider (`${file:/path}`) reads a mounted file, suiting platform-rotated secrets:
confirm the provider is in your distribution (contrib builds include several).

## Network exposure

Recent versions default receivers to `localhost`: safe but unreachable from other containers; use `0.0.0.0` only for ports that should be reachable, protected by NetworkPolicy ([`kubernetes/netpol.yaml`](kubernetes/netpol.yaml)), TLS, or authentication.
Disable unused receivers and Service ports. `zpages` and `pprof` are for operators: keep them on `localhost`, never public. Redact credentials and personal data **before export** (guide 07).

## Verify

`otelcol validate`, then watch exporter logs for connection or TLS errors, send a test span and look for it in the backend (if not: compare the exporter's protocol and port with what the backend listens on), and watch
`otelcol_exporter_send_failed_*` (`./scripts/funnel.sh`).

## Clean up

```bash
./scripts/cleanup.sh
```
