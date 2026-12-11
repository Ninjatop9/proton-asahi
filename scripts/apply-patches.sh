#!/usr/bin/env bash
# Apply Asahi/aarch64 patches onto ./upstream
set -euo pipefail
# shellcheck source=common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

if ! command -v patch >/dev/null 2>&1; then
  die "Missing required command: patch. Install it with: sudo dnf install -y patch (or re-run make deps-nogui / make deps)"
fi

[[ -d "${UPSTREAM_DIR}" ]] || die "Upstream missing. Run scripts/fetch-upstream.sh first."

MARKER="${UPSTREAM_DIR}/.asahi-patches-applied"
FORCE="${FORCE_REPATCH:-0}"

patches_look_applied() {
  grep -q 'updatesDisabledOnLinuxArm64' "${UPSTREAM_DIR}/internal/updater/updater.go" 2>/dev/null \
    && grep -q 'updates disabled on linux/arm64' "${UPSTREAM_DIR}/cmd/launcher/main.go" 2>/dev/null \
    && grep -q 'arm64-linux' "${UPSTREAM_DIR}/internal/frontend/bridge-gui/bridge-gui/build.sh" 2>/dev/null \
    && grep -q '_BRIDGE_QT_LIB_HINTS' "${UPSTREAM_DIR}/internal/frontend/bridge-gui/bridge-gui/DeployLinux.cmake" 2>/dev/null \
    && [[ ! -f "${UPSTREAM_DIR}/internal/updater/updater_linux_arm64.go" ]]
}

if [[ "${FORCE}" != "1" && -f "${MARKER}" ]] && grep -qx "${UPSTREAM_TAG}" "${MARKER}" && patches_look_applied; then
  log "Patches already applied for ${UPSTREAM_TAG}"
  exit 0
fi

# Always reset to a clean tag before applying so leftover untracked files cannot
# collide with the current patch set.
if [[ -d "${UPSTREAM_DIR}/.git" ]]; then
  git -C "${UPSTREAM_DIR}" checkout -f "tags/${UPSTREAM_TAG}" 2>/dev/null \
    || git -C "${UPSTREAM_DIR}" checkout -f "${UPSTREAM_TAG}"
  git -C "${UPSTREAM_DIR}" clean -fd
fi
rm -f "${MARKER}"

shopt -s nullglob
patches=("${ROOT_DIR}/patches/"*.patch)
[[ ${#patches[@]} -gt 0 ]] || die "No patches found in ${ROOT_DIR}/patches"

for patch_file in "${patches[@]}"; do
  log "Applying $(basename "${patch_file}")"
  patch -d "${UPSTREAM_DIR}" -p1 < "${patch_file}"
done

printf '%s\n' "${UPSTREAM_TAG}" > "${MARKER}"
log "All patches applied"
