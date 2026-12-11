#!/usr/bin/env bash
# Create a public GitHub Release and upload the aarch64 RPM/tarball from dist/.
set -euo pipefail
# shellcheck source=common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

require_cmd gh
require_cmd git

if ! gh auth status >/dev/null 2>&1; then
  die "GitHub CLI is not logged in. Run: gh auth login"
fi

TAG="${RELEASE_TAG:-v${VERSION}-asahi1}"
TITLE="${RELEASE_TITLE:-Proton Mail Bridge ${VERSION} (aarch64 / Asahi)}"
NOTES="${RELEASE_NOTES:-Unofficial aarch64 build for Fedora Asahi / Apple silicon. Autoupdate disabled. Built from upstream ${UPSTREAM_TAG}.}"

shopt -s nullglob
assets=(
  "${DIST_DIR}"/protonmail-bridge-*.aarch64.rpm
  "${DIST_DIR}"/protonmail-bridge-*-linux-aarch64.tar.gz
  "${DIST_DIR}"/"${TARBALL_NAME}"
)

# Deduplicate while keeping order
declare -A seen=()
upload=()
for a in "${assets[@]}"; do
  [[ -f "${a}" ]] || continue
  base="$(basename "${a}")"
  [[ -n "${seen[$base]:-}" ]] && continue
  seen[$base]=1
  upload+=("${a}")
done

[[ ${#upload[@]} -gt 0 ]] || die "No artifacts in ${DIST_DIR}. Run make build (and make rpm) first."

# Prefer an explicit github remote; fall back to origin if it points at github.com
REPO_ARG=()
if git remote get-url github >/dev/null 2>&1; then
  url="$(git remote get-url github)"
elif git remote get-url origin >/dev/null 2>&1; then
  url="$(git remote get-url origin)"
else
  die "No git remote found. Add a public GitHub remote named github."
fi

if [[ "${url}" != *github.com* ]]; then
  die "Remote URL is not GitHub (${url}). Add: git remote add github https://github.com/USER/proton-asahi.git"
fi

log "Publishing ${TAG} to ${url}"
log "Assets:"
printf '  %s\n' "${upload[@]}"

if gh release view "${TAG}" >/dev/null 2>&1; then
  log "Release ${TAG} already exists; uploading/replacing assets"
  gh release upload "${TAG}" "${upload[@]}" --clobber
else
  gh release create "${TAG}" "${upload[@]}" \
    --title "${TITLE}" \
    --notes "${NOTES}"
fi

log "Done. Download page:"
gh release view "${TAG}" --json url --jq .url
