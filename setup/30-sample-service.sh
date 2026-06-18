#!/usr/bin/env bash
# Register a sample upstream (httpbin) as a Kong Service + Route via the Admin API.
# Idempotent: uses PUT with a known id/name so re-runs update in place.
. "$(dirname "$0")/../lib/common.sh"

# In local compose, httpbin is reachable from the Kong container at http://httpbin:80.
UPSTREAM_URL="${UPSTREAM_URL:-http://httpbin:80}"

log "Creating service '${SVC_NAME}' -> ${UPSTREAM_URL}"
admin_check PUT "/services/${SVC_NAME}" \
  --data "url=${UPSTREAM_URL}"

log "Creating route '${ROUTE_PATH}' on service '${SVC_NAME}'"
admin_check PUT "/services/${SVC_NAME}/routes/${SVC_NAME}-route" \
  --data "paths[]=${ROUTE_PATH}" \
  --data "strip_path=true"

log "Verifying"
admin GET "/services/${SVC_NAME}" | jq '{name, host, port, protocol}'
admin GET "/services/${SVC_NAME}/routes" | jq '.data[] | {name, paths}'
ok "Sample service + route registered. Try: curl ${PROXY_URL}${ROUTE_PATH}/get"
