#!/usr/bin/env bash
# Enable the http-log plugin so Kong ships per-request API logs to the Elastic Stack's Logstash.
# Optional and not part of run-all.sh: it needs the centralized-logging stack reachable.
# Set LOGSTASH_URL to your Logstash HTTP input (the kong-http-log.conf pipeline).
. "$(dirname "$0")/../lib/common.sh"

LOGSTASH_URL="${LOGSTASH_URL:-http://logstash.logging.svc.cluster.local:8081}"

log "Enabling http-log globally -> ${LOGSTASH_URL}"
admin_check POST "/plugins" \
  --data "name=http-log" \
  --data "config.http_endpoint=${LOGSTASH_URL}" \
  --data "config.method=POST" \
  --data "config.content_type=application/json" \
  --data "config.queue.max_batch_size=10"

ok "http-log enabled. Kong now POSTs per-request JSON to Logstash."
echo "Receiving pipeline: logstash/kong-http-log.conf  ->  data stream logs-kong.proxy-default"
echo "Verify in Kibana once the centralized-logging stack indexes the events."
