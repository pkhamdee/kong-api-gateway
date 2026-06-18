#!/usr/bin/env bash
# Prove Kong resolves a Vault reference at request time. The request-transformer added a header
# X-Vault-Demo: {vault://my-hcv/demo/apikey}. httpbin echoes request headers, so we can read
# back the RESOLVED value (not the literal reference).
. "$(dirname "$0")/../lib/common.sh"

KEY="${DEMO_API_KEY:-demo-secret-key}"
EXPECTED="${EXPECTED_SECRET:-vault-stored-secret}"

log "Request through the gateway; inspect the header Kong injected from Vault"
resp="$(curl -sS -H "apikey: ${KEY}" "${PROXY_URL}${ROUTE_PATH}/get")"
echo "$resp" | jq '.headers | {"X-Vault-Demo"}' 2>/dev/null || echo "$resp"

got="$(echo "$resp" | jq -r '.headers["X-Vault-Demo"] // empty')"
if [[ "$got" == "$EXPECTED" ]]; then
  ok "Kong resolved {vault://my-hcv/demo/apikey} -> '${got}'"
elif [[ "$got" == *"vault://"* ]]; then
  warn "reference was NOT resolved (got the literal '${got}') — check the Vault entity"; exit 1
else
  warn "unexpected value: '${got}' (run setup/50-vault.sh first)"; exit 1
fi
