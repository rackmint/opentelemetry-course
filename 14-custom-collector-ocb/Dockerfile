# Multi-stage: build in a Go image, copy the binary into a minimal base. Use a Go version that matches the Collector release's
# requirement (check the release notes) and consider pinning images by DIGEST.
ARG GO_VERSION=1.24
FROM golang:${GO_VERSION} AS build
ARG OTEL_VERSION=0.163.0
WORKDIR /src
RUN go install go.opentelemetry.io/collector/cmd/builder@v${OTEL_VERSION}
COPY builder-config.yaml .
RUN CGO_ENABLED=0 builder --config builder-config.yaml

FROM gcr.io/distroless/static-debian12:nonroot
COPY --from=build /src/otelcol-custom/otelcol-custom /otelcol-custom
USER nonroot
ENTRYPOINT ["/otelcol-custom"]
CMD ["--config=/etc/otelcol/config.yaml"]
