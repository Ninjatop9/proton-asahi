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

resolve_github_repo() {
  if [[ -n "${GITHUB_REPO:-}" ]]; then
    printf '%s\n' "${GITHUB_REPO}"
    return
  fi

  local url=""
  if git remote get-url github >/dev/null 2>&1; then
    url="$(git remote get-url github)"
  elif git remote get-url origin >/dev/null 2>&1; then
    url="$(git remote get-url origin)"
  else
    die "No git remote found. Create a public repo on GitHub, then:
  git remote add github https://github.com/Ninjatop9/proton-asahi.git
  git push -u github main"
  fi

  # Support https://github.com/owner/repo(.git) and git@github.com:owner/repo.git
  local repo=""
  if [[ "${url}" =~ github.com[:/]([^/]+)/([^/.]+)(\.git)?$ ]]; then
    repo="${BASH_REMATCH[1]}/${BASH_REMATCH[2]}"
  else
    die "Remote URL is not GitHub (${url}).
Add a GitHub remote, for example:
  git remote remove github 2>/dev/null || true
  git remote add github https://github.com/Ninjatop9/proton-asahi.git
  git push -u github main
Or set: GITHUB_REPO=Ninjatop9/proton-asahi make publish-github"
  fi

  if [[ "${repo}" == *YOUR_USER* ]]; then
    die "Remote still uses the YOUR_USER placeholder (${repo}).
Fix it with:
  git remote remove github
  git remote add github https://github.com/Ninjatop9/proton-asahi.git
  git push -u github main"
  fi

  printf '%s\n' "${repo}"
}

GITHUB_REPO_SLUG="$(resolve_github_repo)"

shopt -s nullglob
assets=(
  "${DIST_DIR}"/protonmail-bridge-*.aarch64.rpm
  "${DIST_DIR}"/protonmail-bridge-*-linux-aarch64.tar.gz
  "${DIST_DIR}"/"${TARBALL_NAME}"
)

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

log "Publishing ${TAG} to github.com/${GITHUB_REPO_SLUG}"
log "Assets:"
printf '  %s\n' "${upload[@]}"

# Ensure the repo exists from this account's POV
if ! gh repo view "${GITHUB_REPO_SLUG}" >/dev/null 2>&1; then
  die "GitHub repo not found: ${GITHUB_REPO_SLUG}
Create a public empty repo named proton-asahi under Ninjatop9 on github.com, then:
  git remote remove github 2>/dev/null || true
  git remote add github https://github.com/Ninjatop9/proton-asahi.git
  git push -u github main
  GITHUB_REPO=Ninjatop9/proton-asahi make publish-github"
fi

if gh release view "${TAG}" --repo "${GITHUB_REPO_SLUG}" >/dev/null 2>&1; then
  log "Release ${TAG} already exists; uploading/replacing assets"
  gh release upload "${TAG}" "${upload[@]}" --repo "${GITHUB_REPO_SLUG}" --clobber
else
  gh release create "${TAG}" "${upload[@]}" \
    --repo "${GITHUB_REPO_SLUG}" \
    --title "${TITLE}" \
    --notes "${NOTES}"
fi

log "Done. Download page:"
gh release view "${TAG}" --repo "${GITHUB_REPO_SLUG}" --json url --jq .url
