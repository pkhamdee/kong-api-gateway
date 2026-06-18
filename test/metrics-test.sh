#!/usr/bin/env bash
# Prove the Prometheus plugin is exposing Kong metrics. Generates a little traffic, then
# scrapes /metrics on the Admin API and checks the core series exist.
. "$(dirname "$0")/../lib/common.sh"

KEY="${DEMO_API_KEY:-demo-secret-key}"

log "Generating traffic so counters are non-zero"
for i in $(seq 1 5); do curl -sS -o /dev/null -H "apikey: ${KEY}" "${PROXY_URL}${ROUTE_PATH}/get"; done

log "Scraping ${ADMIN_URL}/metrics"
metrics="$(curl -sS "${ADMIN_URL}/metrics")"

ok_count=0
for series in kong_http_requests_total kong_nginx_connections_total kong_datastore_reachable; do
  if echo "$metrics" | grep -q "^${series}"; then ok "found ${series}"; ok_count=$((ok_count+1)); else warn "missing ${series}"; fi
done

echo "--- sample ---"
echo "$metrics" | grep "^kong_http_requests_total" | head -5

[[ "$ok_count" -ge 1 ]] && ok "Prometheus metrics are exposed (scrape with Prometheus, view in Grafana dashboard 7424)" \
  || { warn "no kong metrics found — is the prometheus plugin enabled (setup/40-plugins.sh)?"; exit 1; }
