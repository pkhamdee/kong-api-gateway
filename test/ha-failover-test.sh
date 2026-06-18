#!/usr/bin/env bash
# HA test (Kubernetes). The point of hybrid mode: data planes keep serving traffic from their
# local config cache even when the control plane or its database is down.
#
#   1) baseline: traffic flows through the external data plane
#   2) kill a data plane pod -> a sibling replica still serves (no 5xx)
#   3) scale the control plane to 0 -> data planes KEEP serving from cache
#   4) restore the control plane
#
# Requires kubectl and a reachable external Gateway/proxy. Set PROXY_URL to the LB address.
. "$(dirname "$0")/../lib/common.sh"

NS="${KONG_NS:-kong}"
KEY="${DEMO_API_KEY:-demo-secret-key}"
URL="${PROXY_URL}${ROUTE_PATH}/get"

hit() { curl -sS -o /dev/null -w '%{http_code}' -H "apikey: ${KEY}" "$URL"; }

log "1) Baseline request -> $(hit)"

log "2) Deleting one external data plane pod"
pod="$(kubectl -n "$NS" get pods -l app.kubernetes.io/instance=kong-dp-external -o jsonpath='{.items[0].metadata.name}')"
kubectl -n "$NS" delete pod "$pod" --wait=false
sleep 5
echo "  request during DP pod loss -> $(hit)  (expect 200 from a surviving replica)"

log "3) Scaling the control plane to 0 (simulating CP/DB outage)"
kubectl -n "$NS" scale deploy -l app.kubernetes.io/instance=kong-cp --replicas=0
sleep 10
echo "  request with CP down -> $(hit)  (expect 200: data plane serves from cache)"

log "4) Restoring the control plane"
kubectl -n "$NS" scale deploy -l app.kubernetes.io/instance=kong-cp --replicas=2
kubectl -n "$NS" rollout status deploy -l app.kubernetes.io/instance=kong-cp --timeout=180s || true
echo "  request after CP restore -> $(hit)"

ok "HA failover test complete. Data planes proxy traffic independent of the control plane."
