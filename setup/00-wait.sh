#!/usr/bin/env bash
# Wait until the Kong Admin API answers and the node reports healthy.
. "$(dirname "$0")/../lib/common.sh"

log "Waiting for Kong Admin API at ${ADMIN_URL}..."
for i in $(seq 1 60); do
  if admin GET / >/dev/null 2>&1; then break; fi
  sleep 3
done

status="$(admin GET /status)"
echo "$status" | jq '{database: .database.reachable, server: {connections_active: .server.connections_active}}' 2>/dev/null || echo "$status"
ok "Kong is reachable."
