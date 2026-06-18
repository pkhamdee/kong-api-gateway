#!/usr/bin/env bash
# Local setup: configure the running compose stack (service, route, plugins).
# For Kubernetes, run 10-helm-install.sh and 20-gateway-api.sh against your cluster instead.
. "$(dirname "$0")/../lib/common.sh"
cd "$(dirname "$0")"

for step in 00-wait.sh 30-sample-service.sh 40-plugins.sh 50-vault.sh; do
  log "RUN $step"; bash "$step"; echo
done
ok "Local Kong configured (service, plugins, Vault)."
echo "Next:  ./test/smoke-test.sh && ./test/route-test.sh && ./test/plugin-test.sh && ./test/vault-test.sh && ./test/metrics-test.sh"
echo "Grafana: http://localhost:3000  |  Prometheus: http://localhost:9090  |  Vault: http://localhost:8200"

