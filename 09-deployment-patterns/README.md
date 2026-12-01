# 09 · Collector Deployment Patterns: No Collector, Agent, and Gateway

The Collector is one binary in several shapes.

| Pattern | What | Good for | Downside |
|---------|------|----------|----------|
| **No Collector** | apps export OTLP straight to a backend | prototypes | every app holds the backend address and credentials; nowhere central to filter, redact, or sample |
| **Agent** | a Collector beside the workload (sidecar, or a DaemonSet: one per node) | host/node metrics, local log files, local enrichment | many instances to configure and upgrade |
| **Gateway** | a central, horizontally scalable service | tail sampling, routing to several backends, rate limiting, holding backend credentials | one more service to run |
| **Agent + gateway** | agents collect and lightly enrich, forward over OTLP to the gateway | production: trivial app config, credentials in one place, one job per layer | |

```text
App ─OTLP─▶ Agent (per node) ─OTLP─▶ Gateway (Deployment) ─▶ Backends
              │ host metrics, logs,         │ tail sampling, routing,
              │ k8s metadata                │ credentials, retries
```

## Run the topology (Compose)

```bash
./09-deployment-patterns/demo.sh
```

[`agent.yaml`](agent.yaml) receives OTLP and host metrics, keeps processing minimal, and forwards to `gateway:4317` with a sending queue and retries. [`gateway.yaml`](gateway.yaml) tags everything `collector.tier=gateway` and prints it.
[`compose.agent-gateway.yaml`](compose.agent-gateway.yaml) wires apps → agent → gateway. Restart the gateway and the agent's queue absorbs the gap.

## The Kubernetes versions

[`kubernetes/agent-config.yaml`](kubernetes/agent-config.yaml) and [`kubernetes/gateway-config.yaml`](kubernetes/gateway-config.yaml) use `k8s_attributes`, which needs a cluster:

- **`passthrough: true` on the agent** only records the pod IP (no Kubernetes API calls). The gateway **can't see where telemetry originated** once it arrives from an agent, so it uses that IP (`pod_association`) to look up namespace, pod, deployment, and node.
- The processor reads pod metadata, so its service account needs [`kubernetes/clusterrole.yaml`](kubernetes/clusterrole.yaml) (the Helm chart's `kubernetesAttributes` preset creates it for you).
- When agents do their own lookups instead of passthrough, set `filter.node_from_env_var` so each agent only watches pods on its own node, keeping API load low on big clusters.

Deploy them with Helm (guide 10) or the Operator (guide 11). Validate them offline: `./scripts/validate-collector-configs.sh`.

## Choosing

| Situation | Use |
|-----------|-----|
| prototype, one or two services | no Collector, or one gateway |
| need node metrics or log files | agent as a DaemonSet |
| several teams, central policy, tail sampling, credentials in one place | agent + gateway |
| strict isolation per team | a gateway per team, optionally a shared platform gateway behind them |

## Operational notes

At least two gateway replicas behind a Service; queues and retries on agents so a gateway restart doesn't lose data; TLS between layers outside a trusted network and authentication where exposed; the same Collector version across layers where you can
(upgrade the gateway first); if you add tail sampling, add the load-balancing tier from guide 08 between agents and the sampler.

## Clean up

```bash
./scripts/cleanup.sh
```
