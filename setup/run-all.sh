#!/usr/bin/env bash
# Local setup: configure the running compose stack (service, route, plugins).
# For Kubernetes, run 10-helm-install.sh and 20-gateway-api.sh against your cluster instead.
. "$(dirname "$0")/../lib/common.sh"
cd "$(dirname "$0")"

for step in 00-wait.sh 30-sample-service.sh 40-plugins.sh; do
  log "RUN $step"; bash "$step"; echo
done
ok "Local Kong configured. Run ./test/smoke-test.sh next."
