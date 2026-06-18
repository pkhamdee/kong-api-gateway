#!/usr/bin/env bash
# Route test: a request through the proxy reaches the upstream microservice.
# key-auth is enabled by setup, so send the API key.
. "$(dirname "$0")/../lib/common.sh"

KEY="${DEMO_API_KEY:-demo-secret-key}"

log "GET ${PROXY_URL}${ROUTE_PATH}/get  (with apikey)"
resp="$(curl -sS -H "apikey: ${KEY}" "${PROXY_URL}${ROUTE_PATH}/get")"
echo "$resp" | jq '{url, headers: (.headers | {Host, "X-Request-Id"})}' 2>/dev/null || echo "$resp"

# httpbin echoes the request; if we got JSON with a url field, routing worked end to end.
if echo "$resp" | jq -e '.url' >/dev/null 2>&1; then
  ok "request routed through the gateway to the upstream"
else
  warn "did not reach upstream as expected"; exit 1
fi
