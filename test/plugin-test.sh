#!/usr/bin/env bash
# Plugin test: prove auth and rate limiting actually enforce.
#   1) no key            -> 401
#   2) valid key         -> 200
#   3) over the limit    -> 429
. "$(dirname "$0")/../lib/common.sh"

KEY="${DEMO_API_KEY:-demo-secret-key}"
URL="${PROXY_URL}${ROUTE_PATH}/get"

log "1) No API key -> expect 401"
code="$(curl -sS -o /dev/null -w '%{http_code}' "$URL")"
echo "  -> $code"; [[ "$code" == "401" ]] && ok "key-auth rejects anonymous" || { warn "expected 401, got $code"; exit 1; }

log "2) Valid API key -> expect 200"
code="$(curl -sS -o /dev/null -w '%{http_code}' -H "apikey: ${KEY}" "$URL")"
echo "  -> $code"; [[ "$code" == "200" ]] && ok "authorized request passes" || { warn "expected 200, got $code"; exit 1; }

log "3) Hammer past the 5/min limit -> expect a 429"
got429=0
for i in $(seq 1 8); do
  code="$(curl -sS -o /dev/null -w '%{http_code}' -H "apikey: ${KEY}" "$URL")"
  echo "  request $i -> $code"
  [[ "$code" == "429" ]] && { got429=1; break; }
done
[[ "$got429" == "1" ]] && ok "rate-limiting returns 429 over the limit" || { warn "never hit 429 (raise request count or lower limit)"; exit 1; }

ok "Plugin test passed."
