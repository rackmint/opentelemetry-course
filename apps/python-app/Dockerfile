# Two targets from one app:
#   plain         no OpenTelemetry at all (the Operator, guide 11, injects the agent into this one)
#   instrumented  adds the distro, the OTLP exporter, and the instrumentation libraries that match the installed packages
FROM python:3.12-slim AS plain
WORKDIR /app
RUN pip install --no-cache-dir flask requests
COPY app.py .
CMD ["python", "app.py"]

FROM plain AS instrumented
RUN pip install --no-cache-dir opentelemetry-distro opentelemetry-exporter-otlp \
 && opentelemetry-bootstrap -a install
