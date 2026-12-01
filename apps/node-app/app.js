// inventory: a tiny Express service. NO OpenTelemetry code: the instrumentation is loaded with
// NODE_OPTIONS="--require @opentelemetry/auto-instrumentations-node/register" (zero-code, guide 06).
const express = require('express');
const app = express();

app.get('/stock', (req, res) => res.json({ widgets: 42 }));

app.get('/slow', async (req, res) => {
  await new Promise((resolve) => setTimeout(resolve, 2500));
  res.json({ widgets: 42, slow: true });
});

app.listen(3000, () => console.log('inventory listening on :3000'));
