#!/usr/bin/env bash
# Wire Kong to HashiCorp Vault: store a secret in Vault, register it as a Kong Vault entity,
# and inject it into requests via a {vault://...} reference. Proves secrets never live in
# Kong config or Git. Local uses Vault dev mode + a root token; production uses Kubernetes auth.
. "$(dirname "$0")/../lib/common.sh"

VAULT_ADDR="${VAULT_ADDR:-http://localhost:8200}"
VAULT_TOKEN="${VAULT_TOKEN:-root}"

log "Storing a demo secret in Vault at secret/demo"
curl -sS -H "X-Vault-Token: ${VAULT_TOKEN}" -X POST "${VAULT_ADDR}/v1/secret/data/demo" \
  -d '{"data":{"apikey":"vault-stored-secret"}}' >/dev/null && ok "secret written" || warn "could not write to Vault"

log "Registering Kong Vault entity 'my-hcv' (HashiCorp backend)"
admin_check PUT "/vaults/my-hcv" \
  --data "name=hcv" \
  --data "config.protocol=http" \
  --data "config.host=vault" \
  --data "config.port=8200" \
  --data "config.kv=v2" \
  --data "config.mount=secret" \
  --data "config.token=${VAULT_TOKEN}"

log "Injecting a Vault-resolved header on '${SVC_NAME}' via request-transformer"
# Kong resolves {vault://...} at request time; the literal reference is never stored expanded.
admin_check POST "/services/${SVC_NAME}/plugins" \
  --data "name=request-transformer" \
  --data "config.add.headers[]=X-Vault-Demo:{vault://my-hcv/demo/apikey}"

ok "Vault wired. Run ./test/vault-test.sh to confirm Kong resolves the reference."
echo "Production note: replace config.token with auth_method=kubernetes (pod ServiceAccount JWT)."
