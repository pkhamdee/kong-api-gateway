#!/usr/bin/env bash
# Enable the plugins every gateway should run: rate limiting, key auth, Prometheus metrics,
# and a correlation id for tracing. Creates a consumer + API key so plugin-test.sh can pass.
. "$(dirname "$0")/../lib/common.sh"

log "Rate limiting: 5 requests/minute on service '${SVC_NAME}'"
admin_check POST "/services/${SVC_NAME}/plugins" \
  --data "name=rate-limiting" \
  --data "config.minute=5" \
  --data "config.policy=local"

log "Key auth on service '${SVC_NAME}'"
admin_check POST "/services/${SVC_NAME}/plugins" \
  --data "name=key-auth"

log "Correlation id (adds X-Kong-Request-Id style header)"
admin_check POST "/services/${SVC_NAME}/plugins" \
  --data "name=correlation-id" \
  --data "config.header_name=X-Request-Id" \
  --data "config.generator=uuid"

log "Prometheus metrics (cluster-wide, scrape /metrics on the Admin API)"
admin_check POST "/plugins" \
  --data "name=prometheus" \
  --data "config.status_code_metrics=true" \
  --data "config.latency_metrics=true" \
  --data "config.bandwidth_metrics=true" \
  --data "config.upstream_health_metrics=true" || true

log "Creating a consumer + API key for testing"
admin_check PUT "/consumers/demo-consumer" >/dev/null
KEY="${DEMO_API_KEY:-demo-secret-key}"
admin_check PUT "/consumers/demo-consumer/key-auth/$(echo -n "$KEY" | md5sum | cut -c1-32)" \
  --data "key=${KEY}" || \
  admin POST "/consumers/demo-consumer/key-auth" --data "key=${KEY}" >/dev/null

log "Plugins on '${SVC_NAME}'"
admin GET "/services/${SVC_NAME}/plugins" | jq '.data[] | .name'
ok "Plugins enabled. Test key: ${KEY}"
