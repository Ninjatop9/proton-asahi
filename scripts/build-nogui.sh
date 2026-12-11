#!/usr/bin/env bash
# Build Proton Mail Bridge CLI-only for Linux aarch64 (fallback when Qt is unavailable).
set -euo pipefail
# shellcheck source=common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

require_linux
require_aarch64
require_cmd make
require_cmd go

SKIP_DEPS=0
SKIP_FETCH=0
for arg in "$@"; do
  case "${arg}" in
    --skip-deps) SKIP_DEPS=1 ;;
    --skip-fetch) SKIP_FETCH=1 ;;
    -h|--help)
      cat <<EOF
Usage: $(basename "$0") [--skip-deps] [--skip-fetch]

Builds Bridge without Qt (CLI / --noninteractive). Still applies the
updater-disable patch so official x86_64 updates cannot replace the binary.
EOF
      exit 0
      ;;
    *) die "Unknown argument: ${arg}" ;;
  esac
done

if [[ "${SKIP_DEPS}" -eq 0 ]]; then
  "${ROOT_DIR}/scripts/install-deps.sh" build-nogui
fi

if [[ "${SKIP_FETCH}" -eq 0 ]]; then
  "${ROOT_DIR}/scripts/fetch-upstream.sh"
fi
"${ROOT_DIR}/scripts/apply-patches.sh"

export CGO_ENABLED=1
export GO111MODULE=on
export BRIDGE_APP_VERSION="${VERSION}+asahi"
export PROTONMAIL_ENV="${PROTONMAIL_ENV:-dev}"
export BUILD_ENV="${BUILD_ENV:-dev}"

log "Building nogui Bridge ${BRIDGE_APP_VERSION}"
make -C "${UPSTREAM_DIR}" build-nogui

STAGE_DIR="${DIST_DIR}/${PACKAGE_NAME}"
rm -rf "${STAGE_DIR}"
mkdir -p "${STAGE_DIR}"

# build-nogui leaves binaries in the upstream root: bridge + proton-bridge (launcher)
for bin in bridge proton-bridge; do
  [[ -x "${UPSTREAM_DIR}/${bin}" ]] || die "Missing binary after nogui build: ${bin}"
  cp -a "${UPSTREAM_DIR}/${bin}" "${STAGE_DIR}/"
done

cp -a "${UPSTREAM_DIR}/LICENSE" "${STAGE_DIR}/" 2>/dev/null || true
cp -a "${UPSTREAM_DIR}/Changelog.md" "${STAGE_DIR}/" 2>/dev/null || true
if [[ -f "${UPSTREAM_DIR}/dist/bridge.svg" ]]; then
  cp -a "${UPSTREAM_DIR}/dist/bridge.svg" "${STAGE_DIR}/logo.svg"
fi
if [[ -f "${UPSTREAM_DIR}/dist/proton-bridge.desktop" ]]; then
  cp -a "${UPSTREAM_DIR}/dist/proton-bridge.desktop" "${STAGE_DIR}/"
fi

cat > "${STAGE_DIR}/ASAHI_README.txt" <<EOF
Proton Mail Bridge ${VERSION} — aarch64 Asahi CLI build (no GUI)
Run: protonmail-bridge --cli
Autoupdate is disabled at compile time. Upgrade by rebuilding this package.
EOF

mkdir -p "${DIST_DIR}"
tar -C "${DIST_DIR}" -czf "${DIST_DIR}/${TARBALL_NAME}" "${PACKAGE_NAME}"

log "Nogui build complete:"
log "  staged: ${STAGE_DIR}"
log "  tarball: ${DIST_DIR}/${TARBALL_NAME}"
file "${STAGE_DIR}/proton-bridge" "${STAGE_DIR}/bridge"
