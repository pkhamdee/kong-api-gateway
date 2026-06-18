# Kong API Gateway on Kubernetes — Reference Project

Companion scripts for the blog post **"Kong API Gateway on Kubernetes: a GitOps, Hybrid-Mode Reference."**
A runnable local stack plus the Kubernetes manifests, GitOps config, and setup/test/day-2
scripts for a production deployment.

Architecture: **hybrid mode** (one control plane with PostgreSQL, two data planes for
external and internal traffic), config managed as code through **Terraform + Atlantis**
(GitLab), with **decK** for declarative sync/backup and **Konga** as a read-only GUI.

Built and verified against **Kong Gateway 3.x** and **Kong Ingress Controller 3.5.x** (June 2026).

## What's here

```
kong-api-gateway/
├── compose/                 # Local end-to-end stack on one machine
│   ├── docker-compose.yml   #   Kong + Postgres + Konga + httpbin + Vault + Prometheus + Grafana
│   ├── .env.example
│   ├── prometheus/          #   scrape config for Kong /metrics
│   └── grafana/             #   datasource + slim Kong dashboard (provisioned)
├── k8s/                     # Kubernetes (NKP) production manifests
│   ├── 00-namespaces.yaml
│   ├── 01-postgres-cnpg.yaml          # HA Postgres (CloudNativePG) for the control plane
│   ├── helm-values-control-plane.yaml # Kong CP: Admin API + KIC, hybrid
│   ├── helm-values-dp-external.yaml   # Kong data plane: public traffic
│   ├── helm-values-dp-internal.yaml   # Kong data plane: cluster-internal traffic
│   ├── gateway-api.yaml               # GatewayClass + external/internal Gateways + HTTPRoute
│   ├── traffic-patterns.yaml          # north-south vs east-west wiring + NetworkPolicy
│   ├── kong-plugins.yaml              # API lifecycle: auth, quota, transform, cache, validate
│   ├── vault-helm-values.yaml         # HashiCorp Vault (HA, Raft) for secrets
│   ├── kong-vault.yaml                # KongVault: reference Vault secrets via Kubernetes auth
│   ├── monitoring/                    # ServiceMonitor + kube-prometheus-stack values
│   ├── kong-logging.yaml              # http-log plugin -> Elastic Stack (Logstash)
│   └── konga.yaml                     # Read-only GUI
├── logstash/
│   └── kong-http-log.conf   # receiving pipeline for the Elastic logging stack
├── gitops/                  # Config as code (the Atlantis + Terraform flow from the diagram)
│   ├── terraform/           # Kong provider: services, routes, plugins; S3 state
│   ├── atlantis.yaml
│   └── deck/kong.yaml       # decK declarative alternative / backup format
├── lib/common.sh            # Shared env + helpers (admin API, proxy URLs)
├── setup/                   # Build it (idempotent, run in order)
│   ├── 00-wait.sh
│   ├── 10-helm-install.sh
│   ├── 20-gateway-api.sh
│   ├── 30-sample-service.sh
│   ├── 40-plugins.sh
│   ├── 50-vault.sh          # wire Kong to HashiCorp Vault
│   ├── 60-monitoring.sh     # install kube-prometheus-stack + ServiceMonitor (K8s)
│   ├── 70-logging-elastic.sh # ship API logs to the Elastic Stack via http-log (optional)
│   └── run-all.sh
├── test/                    # Prove it works
│   ├── smoke-test.sh        # admin /status, proxy reachable
│   ├── route-test.sh        # request reaches the upstream through the gateway
│   ├── plugin-test.sh       # 401 without key, 429 over rate limit
│   ├── vault-test.sh        # Kong resolves a {vault://...} reference
│   ├── metrics-test.sh      # Prometheus metrics exposed
│   └── ha-failover-test.sh  # kill a data plane / control plane, traffic continues
└── day2/                    # Operate it
    ├── health-check.sh
    ├── config-backup.sh     # deck gateway dump
    ├── rolling-restart.sh
    └── add-data-plane.sh
```

## Prerequisites

- Docker + Docker Compose v2, `curl`, `jq`
- For Kubernetes: `kubectl`, `helm`, and (optionally) `deck`

## Quick start (local)

```bash
cd compose
cp .env.example .env          # set passwords
docker compose up -d          # Kong + Postgres + Konga + httpbin + Vault + Prometheus + Grafana
cd ..

export ADMIN_URL="http://localhost:8001"
export PROXY_URL="http://localhost:8000"

./setup/run-all.sh            # service, route, plugins, Vault
./test/smoke-test.sh && ./test/route-test.sh && ./test/plugin-test.sh
./test/vault-test.sh          # Kong resolves a {vault://...} secret
./test/metrics-test.sh        # Prometheus metrics exposed
```

- Konga (read-only GUI): <http://localhost:1337>
- Grafana: <http://localhost:3000> (admin / `GRAFANA_PASSWORD`; import dashboard **7424** for the full Kong board)
- Prometheus: <http://localhost:9090>  ·  Vault: <http://localhost:8200> (token `root`)

## How this maps to the blog post

| Blog section | Files |
|---|---|
| Hybrid mode: CP + 2 data planes | `k8s/helm-values-*.yaml` |
| HA Postgres for the control plane | `k8s/01-postgres-cnpg.yaml` |
| Routing with the Gateway API | `k8s/gateway-api.yaml`, `setup/20-gateway-api.sh` |
| North-south vs east-west traffic | `k8s/traffic-patterns.yaml` (external/internal routes + NetworkPolicy) |
| API lifecycle beyond routing | `k8s/kong-plugins.yaml` (auth, quota, transform, cache, validate) |
| GitOps with Terraform + Atlantis | `gitops/terraform/`, `gitops/atlantis.yaml` |
| Declarative config / backup with decK | `gitops/deck/kong.yaml`, `day2/config-backup.sh` |
| Plugins (auth, rate limit, metrics) | `setup/40-plugins.sh`, `test/plugin-test.sh` |
| Secrets with HashiCorp Vault | `setup/50-vault.sh`, `k8s/kong-vault.yaml`, `k8s/vault-helm-values.yaml`, `test/vault-test.sh` |
| Monitoring (Prometheus + Grafana) | `setup/60-monitoring.sh`, `k8s/monitoring/`, `compose/grafana/`, `test/metrics-test.sh` |
| API logs to the Elastic Stack | `k8s/kong-logging.yaml`, `setup/70-logging-elastic.sh`, `logstash/kong-http-log.conf` |
| Proving HA | `test/ha-failover-test.sh` |
| Day-2 operations | everything in `day2/` |

> **Scope note:** the local compose runs a single DB-backed Kong node so it fits on a laptop.
> Production (the `k8s/` manifests) runs hybrid mode: a control plane with HA Postgres and two
> data plane deployments. The config and plugins are identical against both.

> **Konga note:** Konga is a community GUI used here read-only, matching the reference diagram.
> Manage configuration through Terraform/decK, not the GUI. For an official UI use Kong Manager
> (Enterprise) or Konnect.
