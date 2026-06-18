#!/usr/bin/env bash
# Back up the full gateway configuration to a timestamped decK YAML file.
# This is your declarative snapshot: restore with `deck gateway sync <file>`.
. "$(dirname "$0")/../lib/common.sh"

OUT_DIR="${OUT_DIR:-backups}"
mkdir -p "$OUT_DIR"
STAMP="$(date -u +%Y%m%d-%H%M%S)"
FILE="${OUT_DIR}/kong-config-${STAMP}.yaml"

if command -v deck >/dev/null 2>&1; then
  log "Dumping config with decK -> ${FILE}"
  deck gateway dump --kong-addr "${ADMIN_URL}" -o "${FILE}"
  ok "Backup written: ${FILE}"
  echo "Restore with: deck gateway sync --kong-addr ${ADMIN_URL} ${FILE}"
else
  warn "deck not installed; falling back to raw Admin API export"
  admin GET "/config" 2>/dev/null > "${FILE}.json" || {
    for e in services routes plugins consumers upstreams; do
      admin GET "/${e}?size=1000" > "${OUT_DIR}/${e}-${STAMP}.json"
    done
  }
  ok "Raw export written under ${OUT_DIR}/ (install deck for a single declarative file)"
fi
