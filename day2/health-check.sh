#!/usr/bin/env bash
# Daily health: control plane status, DB reachability, and data-plane sync state.
. "$(dirname "$0")/../lib/common.sh"

log "Control plane /status"
admin GET /status | jq '{db_reachable: .database.reachable, active_conns: .server.connections_active, reqs: .server.total_requests}'

log "Connected data planes (hybrid mode): last sync per node"
# Available on the control plane Admin API in hybrid deployments.
admin GET /clustering/data-planes 2>/dev/null \
  | jq '.data[]? | {hostname, ip, version, sync_status, last_seen}' 2>/dev/null \
  || warn "/clustering/data-planes not available (DB-backed single node has no data planes)"

log "Counts: services / routes / plugins / consumers"
for entity in services routes plugins consumers; do
  n="$(admin GET "/${entity}?size=1000" | jq '.data | length')"
  printf '  %-10s %s\n' "$entity" "$n"
done

ok "Health check done."
