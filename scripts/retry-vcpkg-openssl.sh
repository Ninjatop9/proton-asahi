#!/usr/bin/env bash
# Clean and rebuild only openssl:arm64-linux with low parallelism, then grpc+sentry.
set -euo pipefail
# shellcheck source=common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

require_linux
require_aarch64

VCPKG_ROOT="${UPSTREAM_DIR}/extern/vcpkg"
[[ -x "${VCPKG_ROOT}/vcpkg" ]] || die "vcpkg missing. Start a GUI build once so the submodule bootstraps, or run: git -C upstream submodule update --init --recursive extern/vcpkg"

export VCPKG_MAX_CONCURRENCY="${VCPKG_MAX_CONCURRENCY:-2}"
log "VCPKG_MAX_CONCURRENCY=${VCPKG_MAX_CONCURRENCY}"

cd "${VCPKG_ROOT}"
./vcpkg remove openssl:arm64-linux || true
rm -rf buildtrees/openssl
./vcpkg install openssl:arm64-linux
./vcpkg install sentry-native:arm64-linux grpc:arm64-linux

log "vcpkg openssl/grpc/sentry installed. Re-run: make build"
