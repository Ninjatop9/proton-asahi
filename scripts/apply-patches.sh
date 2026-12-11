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
if [[ -f "${MARKER}" ]] && grep -qx "${UPSTREAM_TAG}" "${MARKER}"; then
  log "Patches already applied for ${UPSTREAM_TAG}"
  exit 0
fi

# Reset to clean tag if re-applying
if [[ -d "${UPSTREAM_DIR}/.git" ]]; then
  git -C "${UPSTREAM_DIR}" checkout -f "tags/${UPSTREAM_TAG}" 2>/dev/null \
    || git -C "${UPSTREAM_DIR}" checkout -f "${UPSTREAM_TAG}"
  git -C "${UPSTREAM_DIR}" clean -fd
fi

shopt -s nullglob
patches=("${ROOT_DIR}/patches/"*.patch)
[[ ${#patches[@]} -gt 0 ]] || die "No patches found in ${ROOT_DIR}/patches"

for patch_file in "${patches[@]}"; do
  log "Applying $(basename "${patch_file}")"
  patch -d "${UPSTREAM_DIR}" -p1 < "${patch_file}"
done

printf '%s\n' "${UPSTREAM_TAG}" > "${MARKER}"
log "All patches applied"
