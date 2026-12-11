#!/usr/bin/env bash
# Build an aarch64 RPM from dist/protonmail-bridge-*-linux-aarch64.tar.gz
set -euo pipefail
# shellcheck source=common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

require_linux
require_cmd rpmbuild
require_cmd tar

TARBALL="${DIST_DIR}/${TARBALL_NAME}"
[[ -f "${TARBALL}" ]] || die "Missing ${TARBALL}. Run scripts/build.sh (or build-nogui.sh) first."

RPM_TOP="${ROOT_DIR}/rpmbuild"
rm -rf "${RPM_TOP}"
mkdir -p "${RPM_TOP}"/{BUILD,RPMS,SOURCES,SPECS,SRPMS}

cp -a "${TARBALL}" "${RPM_TOP}/SOURCES/${TARBALL_NAME}"
cp -a "${ROOT_DIR}/packaging/protonmail-bridge.wrapper" "${RPM_TOP}/SOURCES/protonmail-bridge"
cp -a "${ROOT_DIR}/packaging/protonmail-bridge.desktop" "${RPM_TOP}/SOURCES/protonmail-bridge.desktop"
cp -a "${ROOT_DIR}/packaging/protonmail-bridge.service" "${RPM_TOP}/SOURCES/protonmail-bridge.service"
cp -a "${ROOT_DIR}/packaging/protonmail-bridge.svg" "${RPM_TOP}/SOURCES/protonmail-bridge.svg"
cp -a "${ROOT_DIR}/packaging/protonmail-bridge.spec" "${RPM_TOP}/SPECS/protonmail-bridge.spec"

log "Running rpmbuild for ${PACKAGE_NAME}-${VERSION}"
rpmbuild \
  --define "_topdir ${RPM_TOP}" \
  --define "bridge_version ${VERSION}" \
  --define "bridge_tarball ${TARBALL_NAME}" \
  -bb "${RPM_TOP}/SPECS/protonmail-bridge.spec"

mapfile -t rpms < <(find "${RPM_TOP}/RPMS" -name '*.rpm' -type f)
[[ ${#rpms[@]} -gt 0 ]] || die "rpmbuild produced no RPMs"

mkdir -p "${DIST_DIR}"
for rpm in "${rpms[@]}"; do
  cp -a "${rpm}" "${DIST_DIR}/"
  log "RPM: ${DIST_DIR}/$(basename "${rpm}")"
done
