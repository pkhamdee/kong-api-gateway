#!/usr/bin/env bash
# Shared environment and helpers for the Kong scripts.
# Source from every script: . "$(dirname "$0")/../lib/common.sh"
set -euo pipefail

# Admin API (control plane). Local compose exposes it on 8001; in K8s, port-forward the CP.
ADMIN_URL="${ADMIN_URL:-http://localhost:8001}"
# Proxy (data plane). Local: 8000 (http) / 8443 (https).
PROXY_URL="${PROXY_URL:-http://localhost:8000}"
PROXY_TLS="${PROXY_TLS:-https://localhost:8443}"

# Sample upstream service registered by setup/30-sample-service.sh
SVC_NAME="${SVC_NAME:-httpbin}"
ROUTE_PATH="${ROUTE_PATH:-/httpbin}"

# admin METHOD PATH [DATA...]   -> curl the Admin API, print body
admin() {
  local method="$1" path="$2"; shift 2
  curl -sS -X "$method" "${ADMIN_URL}${path}" "$@"
}

# admin_check METHOD PATH [curl args] -> fail script on HTTP >= 400 (409 treated as OK/idempotent)
admin_check() {
  local method="$1" path="$2"; shift 2
  local code
  code="$(curl -sS -o /tmp/kong_resp.$$ -w '%{http_code}' -X "$method" "${ADMIN_URL}${path}" "$@")"
  cat /tmp/kong_resp.$$; echo; rm -f /tmp/kong_resp.$$
  if [[ "$code" == "409" ]]; then warn "already exists (HTTP 409), continuing"; return 0; fi
  if [[ "$code" -ge 400 ]]; then echo "ERROR: $method $path -> HTTP $code" >&2; return 1; fi
}

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m  ✓\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m  ! \033[0m %s\n' "$*"; }

require() { command -v "$1" >/dev/null 2>&1 || { echo "missing dependency: $1" >&2; exit 1; }; }
require curl
require jq
