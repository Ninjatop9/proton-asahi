#!/usr/bin/env bash
# Print the useful bits from a failed vcpkg openssl:arm64-linux build.
set -euo pipefail
# shellcheck source=common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

BT="${UPSTREAM_DIR}/extern/vcpkg/buildtrees/openssl"
if [[ ! -d "${BT}" ]]; then
  log "No openssl buildtree at ${BT} (often means vcpkg already succeeded and cleaned, or GUI failed later)."
  exit 0
fi

log "openssl buildtree: ${BT}"
ls -la "${BT}" | head -40 || true

shopt -s nullglob
logs=(
  "${BT}"/build-arm64-linux-*-err.log
  "${BT}"/build-arm64-linux-*-out.log
  "${BT}"/install-arm64-linux-*-err.log
  "${BT}"/install-arm64-linux-*-out.log
  "${BT}"/config-arm64-linux-*-err.log
  "${BT}"/config-arm64-linux-*-out.log
)

if [[ ${#logs[@]} -eq 0 ]]; then
  die "No openssl log files found under ${BT}"
fi

for f in "${logs[@]}"; do
  echo
  echo "===== $(basename "${f}") (last 80 lines) ====="
  tail -n 80 "${f}" || true
done

echo
log "Lines matching error/killed/fatal:"
rg -n -i 'error:|fatal|killed|undefined reference|No space|Cannot allocate' "${logs[@]}" 2>/dev/null | tail -n 80 || true
