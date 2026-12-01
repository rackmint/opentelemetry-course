# 14 · Build a Custom Collector with the OpenTelemetry Collector Builder

Prebuilt images are convenient but broad: **contrib** has hundreds of components you'll never use, **core** has too few. With `ocb` you build exactly the Collector you need from one YAML manifest, so the whole process stays config-driven. Needs Docker (Go runs inside the build).

```bash
OTEL_VERSION=<release> ./14-custom-collector-ocb/build.sh        # renders the manifest, builds otelcol-custom:local
./14-custom-collector-ocb/smoke-test.sh
```

## When to build your own

A smaller binary and fewer dependencies to patch; a policy that requires building from source and controlling the supply chain; a component that isn't in any official distribution (in-house). **If none apply, use the official distributions:** building your own means
you rebuild whenever a component gets a security fix.

## The manifest

[`builder-config.yaml.tmpl`](builder-config.yaml.tmpl) (rendered to `builder-config.yaml` by `build.sh`):

- Each entry is a Go module and version (`gomod`). Contrib components live under `github.com/open-telemetry/opentelemetry-collector-contrib/...`, core ones under `go.opentelemetry.io/collector/...`.
- **Component versions must be compatible**: core, contrib, and the builder are released together; keep all on the **same** release or you get compile errors. `0.163.0` is an example: use a current release.
- **Providers** decide which config sources work (`${env:VAR}`, `${file:/path}`). Omit the section and ocb includes the defaults; if you list them, provider modules have **their own version numbers** (often `v1.x`).
- Copy module paths from each component's README or the contrib distribution's own manifest, not from memory. `replaces:` substitutes a local fork; `gomod` entries can point at private repositories.
- The install route without Docker: download the binary from the Collector's releases or `go install go.opentelemetry.io/collector/cmd/builder@v<version>` (same version as the components; needs the Go toolchain).

## Build and run

The output is generated Go source plus a binary. Check it:

```bash
otelcol-custom components                                   # what was compiled in
otelcol-custom validate --config=config.yaml
```

If a config references a component that wasn't built in, the Collector fails at startup and **names it**: [`missing-component.yaml`](missing-component.yaml) shows this (add it to the manifest and rebuild).

## Package as an image

[`Dockerfile`](Dockerfile): a multi-stage build into `distroless/static:nonroot`. Use the Go version the release requires and consider pinning by digest. Publish from CI and deploy like any official image: the Helm chart (`image.repository`/`image.tag`, guide 10) or the Operator (`spec.image`, guide 11).
**The Helm chart's presets assume particular components exist**: with a custom image, configure receivers and processors yourself or confirm each one a preset needs was included.

## Keep it maintainable

Keep the manifest in Git and build in CI, not on laptops; rebuild on new Collector releases and security advisories that touch components you use (Renovate or Dependabot can watch the version strings);
run `components` and a smoke test with a representative config in CI so a missing component is caught before deployment; start from the contrib manifest and remove what you don't use, rather than building up from zero.

## Clean up

```bash
docker rmi otelcol-custom:local
```
