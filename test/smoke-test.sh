#!/usr/bin/env bash
# Smoke test: Admin API healthy, database reachable, proxy listening.
. "$(dirname "$0")/../lib/common.sh"

log "Admin API /status"
status="$(admin GET /status)"
echo "$status" | jq '{db_reachable: .database.reachable, active: .server.connections_active}'
[[ "$(echo "$status" | jq -r '.database.reachable')" == "true" ]] && ok "database reachable" || { warn "DB not reachable"; exit 1; }

log "Kong node info"
admin GET / | jq '{version, hostname, node_id}'

log "Proxy responds (expect 404 'no Route matched' before routes exist, or 200 after)"
code="$(curl -sS -o /dev/null -w '%{http_code}' "${PROXY_URL}/")"
echo "proxy / -> HTTP $code"
[[ "$code" =~ ^(404|200)$ ]] && ok "proxy is listening" || { warn "unexpected proxy status $code"; exit 1; }

ok "Smoke test passed."
