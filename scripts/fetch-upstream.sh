#!/usr/bin/env bash
# Clone or update the pinned Proton Mail Bridge tag into ./upstream
set -euo pipefail
# shellcheck source=common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

require_cmd git

log "Fetching upstream ${UPSTREAM_REPO_URL} @ ${UPSTREAM_TAG}"

if [[ -d "${UPSTREAM_DIR}/.git" ]]; then
  git -C "${UPSTREAM_DIR}" fetch --tags --force origin
else
  rm -rf "${UPSTREAM_DIR}"
  git clone --filter=blob:none --branch "${UPSTREAM_TAG}" --depth 1 \
    "${UPSTREAM_REPO_URL}" "${UPSTREAM_DIR}"
fi

git -C "${UPSTREAM_DIR}" checkout -f "tags/${UPSTREAM_TAG}" 2>/dev/null \
  || git -C "${UPSTREAM_DIR}" checkout -f "${UPSTREAM_TAG}"

# Drop previous patch artifacts (untracked stub files, marker, build junk).
# Without this, a leftover updater_linux_arm64.go + clean updater.go causes
# "redeclared in this block" on the next build.
git -C "${UPSTREAM_DIR}" clean -fd
rm -f "${UPSTREAM_DIR}/.asahi-patches-applied"

log "Upstream ready at ${UPSTREAM_DIR} ($(git -C "${UPSTREAM_DIR}" rev-parse --short HEAD))"
