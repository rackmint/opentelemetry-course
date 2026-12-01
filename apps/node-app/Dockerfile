# plain: no OpenTelemetry (the Operator injects it, guide 11). instrumented: adds the API and the auto-instrumentation bundle.
# Pin the OpenTelemetry package versions you have tested; they are unpinned here for the lab.
FROM node:20-slim AS plain
WORKDIR /app
COPY package.json .
RUN npm install --omit=dev
COPY app.js .
CMD ["node", "app.js"]

FROM plain AS instrumented
RUN npm install --save @opentelemetry/api @opentelemetry/auto-instrumentations-node
