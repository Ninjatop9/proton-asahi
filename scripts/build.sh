#!/usr/bin/env bash
# Build Proton Mail Bridge with GUI for Linux aarch64 (Fedora Asahi).
set -euo pipefail
# shellcheck source=common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

require_linux
require_aarch64
require_cmd make
require_cmd go
require_cmd cmake
require_cmd ninja
require_cmd pkg-config

SKIP_DEPS=0
SKIP_FETCH=0
for arg in "$@"; do
  case "${arg}" in
    --skip-deps) SKIP_DEPS=1 ;;
    --skip-fetch) SKIP_FETCH=1 ;;
    -h|--help)
      cat <<EOF
Usage: $(basename "$0") [--skip-deps] [--skip-fetch]

Builds the full GUI Bridge for aarch64, applies Asahi patches (including
compile-time updater disable), and stages artifacts under dist/.
EOF
      exit 0
      ;;
    *) die "Unknown argument: ${arg}" ;;
  esac
done

if [[ "${SKIP_DEPS}" -eq 0 ]]; then
  "${ROOT_DIR}/scripts/install-deps.sh" build
fi

if [[ "${SKIP_FETCH}" -eq 0 ]]; then
  "${ROOT_DIR}/scripts/fetch-upstream.sh"
fi
"${ROOT_DIR}/scripts/apply-patches.sh"

# Ensure qmake6 is discoverable if only qt6 tools are installed.
if ! command -v qmake >/dev/null 2>&1; then
  if command -v qmake6 >/dev/null 2>&1; then
    export PATH="$(dirname "$(command -v qmake6)"):${PATH}"
    # Some Bridge tooling looks specifically for `qmake`.
    tmp_bin="$(mktemp -d)"
    ln -sf "$(command -v qmake6)" "${tmp_bin}/qmake"
    export PATH="${tmp_bin}:${PATH}"
    log "Using qmake6 as qmake via ${tmp_bin}/qmake"
  else
    die "qmake/qmake6 not found. Install Qt 6 development packages (see scripts/install-deps.sh)."
  fi
fi

export CGO_ENABLED=1
export GO111MODULE=on
export BRIDGE_APP_VERSION="${VERSION}+asahi"
export PROTONMAIL_ENV="${PROTONMAIL_ENV:-dev}"
export BUILD_ENV="${BUILD_ENV:-dev}"

# vcpkg's openssl/grpc builds are memory-heavy. On an 8–16 GB Asahi/Mac VM,
# unbounded -j often gets the openssl:arm64-linux compile OOM-killed.
if [[ -z "${VCPKG_MAX_CONCURRENCY:-}" ]]; then
  mem_kb="$(awk '/MemAvailable:/ {print $2}' /proc/meminfo 2>/dev/null || echo 0)"
  if [[ "${mem_kb}" -gt 0 && "${mem_kb}" -lt 8000000 ]]; then
    export VCPKG_MAX_CONCURRENCY=2
    log "Low RAM detected (${mem_kb} kB available); VCPKG_MAX_CONCURRENCY=2"
  else
    export VCPKG_MAX_CONCURRENCY=4
  fi
fi

log "Building GUI Bridge ${BRIDGE_APP_VERSION} (this can take a long time; vcpkg pulls grpc/sentry)"
if ! make -C "${UPSTREAM_DIR}" build; then
  log "GUI build failed. Dumping openssl/vcpkg error tails if present:"
  "${ROOT_DIR}/scripts/diagnose-vcpkg-openssl.sh" || true
  die "make build failed"
fi

DEPLOY_SRC="${UPSTREAM_DIR}/cmd/Desktop-Bridge/deploy/linux"
[[ -d "${DEPLOY_SRC}" ]] || die "Expected deploy dir missing: ${DEPLOY_SRC}"

STAGE_DIR="${DIST_DIR}/${PACKAGE_NAME}"
rm -rf "${STAGE_DIR}"
mkdir -p "${STAGE_DIR}"
cp -a "${DEPLOY_SRC}/." "${STAGE_DIR}/"

# Prefer launcher binary name used by packaging wrapper.
if [[ -x "${STAGE_DIR}/proton-bridge" ]]; then
  :
elif [[ -x "${STAGE_DIR}/bridge" ]]; then
  die "Deploy dir has bridge but not proton-bridge launcher; unexpected layout"
fi

# Keep a clean updates cache instruction file for packagers.
cat > "${STAGE_DIR}/ASAHI_README.txt" <<EOF
Proton Mail Bridge ${VERSION} — aarch64 Asahi build
Autoupdate is disabled at compile time. Upgrade by rebuilding this package.
EOF

mkdir -p "${DIST_DIR}"
tar -C "${DIST_DIR}" -czf "${DIST_DIR}/${TARBALL_NAME}" "${PACKAGE_NAME}"

log "Build complete:"
log "  staged: ${STAGE_DIR}"
log "  tarball: ${DIST_DIR}/${TARBALL_NAME}"
file "${STAGE_DIR}/proton-bridge" || true
file "${STAGE_DIR}/bridge" 2>/dev/null || true
file "${STAGE_DIR}/bridge-gui" 2>/dev/null || true
