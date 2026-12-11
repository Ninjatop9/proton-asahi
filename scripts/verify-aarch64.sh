#!/usr/bin/env bash
# Smoke-test a staged or installed aarch64 Bridge build (run inside Fedora aarch64 VM / Asahi).
set -euo pipefail
# shellcheck source=common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

require_linux
require_aarch64
require_cmd file

PASS=0
FAIL=0
WARN=0

ok()   { PASS=$((PASS + 1)); log "PASS: $*"; }
fail() { FAIL=$((FAIL + 1)); log "FAIL: $*"; }
warn() { WARN=$((WARN + 1)); log "WARN: $*"; }

BRIDGE_ROOT="${1:-${DIST_DIR}/${PACKAGE_NAME}}"
if [[ ! -d "${BRIDGE_ROOT}" ]] && [[ -x /usr/lib/protonmail/bridge/proton-bridge ]]; then
  BRIDGE_ROOT="/usr/lib/protonmail/bridge"
fi

[[ -d "${BRIDGE_ROOT}" ]] || die "Bridge directory not found: ${BRIDGE_ROOT} (build first or pass a path)"

expect_aarch64_elf() {
  local path="$1"
  [[ -e "${path}" ]] || { fail "missing ${path}"; return; }
  local info
  info="$(file -b "${path}")"
  if echo "${info}" | grep -Eqi 'ARM aarch64|aarch64'; then
    ok "$(basename "${path}") is aarch64 (${info})"
  else
    fail "$(basename "${path}") is not aarch64: ${info}"
  fi
}

log "Verifying Bridge tree at ${BRIDGE_ROOT}"
log "Host: $(uname -s) $(uname -m)"

expect_aarch64_elf "${BRIDGE_ROOT}/proton-bridge"
expect_aarch64_elf "${BRIDGE_ROOT}/bridge"
if [[ -e "${BRIDGE_ROOT}/bridge-gui" ]]; then
  expect_aarch64_elf "${BRIDGE_ROOT}/bridge-gui"
else
  warn "bridge-gui missing (CLI-only / nogui build)"
fi

# Patches present in an upstream checkout (optional)
if [[ -d "${UPSTREAM_DIR}" ]]; then
  if grep -q 'arm64-linux' "${UPSTREAM_DIR}/internal/frontend/bridge-gui/bridge-gui/build.sh" 2>/dev/null; then
    ok "vcpkg arm64-linux patch present in upstream tree"
  else
    warn "upstream tree present but vcpkg arm64 hunk not found (ok if you only copied dist/)"
  fi
  if grep -q 'updatesDisabledOnLinuxArm64' "${UPSTREAM_DIR}/internal/updater/updater.go" 2>/dev/null; then
    ok "updater disables downloads on linux/arm64"
  else
    fail "updater aarch64 disable missing — re-run: FORCE_REPATCH=1 ./scripts/apply-patches.sh"
  fi
  if [[ -f "${UPSTREAM_DIR}/internal/updater/updater_linux_arm64.go" ]]; then
    fail "stale updater_linux_arm64.go present (causes redeclaration); run: git -C upstream clean -fd && FORCE_REPATCH=1 ./scripts/apply-patches.sh"
  fi
  if grep -q 'updates disabled on linux/arm64' "${UPSTREAM_DIR}/cmd/launcher/main.go" 2>/dev/null; then
    ok "launcher skips updates folder on linux/arm64"
  else
    fail "launcher aarch64 update skip missing"
  fi
fi

# Stale official updates are the classic failure mode
UPDATES_DIR="${XDG_DATA_HOME:-${HOME}/.local/share}/protonmail/bridge-v3/updates"
if [[ -d "${UPDATES_DIR}" ]]; then
  mapfile -t update_bins < <(find "${UPDATES_DIR}" -type f -name 'proton-bridge' -o -name 'bridge' -o -name 'bridge-gui' 2>/dev/null || true)
  if [[ ${#update_bins[@]} -eq 0 ]]; then
    ok "no Bridge binaries under updates cache"
  else
    for b in "${update_bins[@]}"; do
      info="$(file -b "${b}")"
      if echo "${info}" | grep -Eqi 'x86-64|Intel 80386|x86_64'; then
        fail "x86 update binary present (will break launch): ${b} (${info})"
      elif echo "${info}" | grep -Eqi 'ARM aarch64|aarch64'; then
        warn "aarch64 binary in updates cache (unusual for this port): ${b}"
      else
        warn "unrecognized update binary: ${b} (${info})"
      fi
    done
  fi
else
  ok "no updates cache directory yet"
fi

# Help output should at least start (may fail without keyring; treat that as warn)
LAUNCHER="${BRIDGE_ROOT}/proton-bridge"
if [[ -x "${LAUNCHER}" ]]; then
  set +e
  out="$("${LAUNCHER}" --help 2>&1)"
  rc=$?
  set -e
  if [[ ${rc} -eq 0 ]] || echo "${out}" | grep -qiE 'usage|proton|bridge|flag'; then
    ok "launcher responds to --help"
  elif echo "${out}" | grep -qiE 'keychain|keyring|secret'; then
    warn "launcher needs keyring before full start (expected on fresh VM without gnome-keyring session)"
  else
    warn "launcher --help exited ${rc}: $(echo "${out}" | head -c 240)"
  fi
fi

# Secret service probe
if command -v busctl >/dev/null 2>&1; then
  if busctl --user list 2>/dev/null | grep -q org.freedesktop.secrets; then
    ok "org.freedesktop.secrets is on the user bus"
  else
    warn "org.freedesktop.secrets not found — install/start gnome-keyring before login"
  fi
fi

echo
log "Summary: ${PASS} passed, ${WARN} warnings, ${FAIL} failed"
[[ "${FAIL}" -eq 0 ]] || exit 1
