#!/usr/bin/env bash
# Push this project's source to the public GitHub repo Ninjatop9/proton-asahi.
set -euo pipefail
# shellcheck source=common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

GITHUB_REPO_SLUG="${GITHUB_REPO:-Ninjatop9/proton-asahi}"
GITHUB_URL="https://github.com/${GITHUB_REPO_SLUG}.git"

require_cmd git

if command -v gh >/dev/null 2>&1; then
  if ! gh auth status >/dev/null 2>&1; then
    die "Run: gh auth login   (needed to push to GitHub)"
  fi
  if ! gh repo view "${GITHUB_REPO_SLUG}" >/dev/null 2>&1; then
    log "Creating public repo ${GITHUB_REPO_SLUG}"
    gh repo create "${GITHUB_REPO_SLUG}" --public --description "Proton Mail Bridge for Fedora Asahi / aarch64" --confirm
  fi
fi

if git remote get-url github >/dev/null 2>&1; then
  git remote set-url github "${GITHUB_URL}"
else
  git remote add github "${GITHUB_URL}"
fi

log "Fetching github remote"
git fetch github 2>/dev/null || true

log "Pushing main -> ${GITHUB_URL}"
# GitHub repo may have been created with a stub README/LICENSE; replace with this tree.
git push -u github main --force

log "Source is on GitHub: https://github.com/${GITHUB_REPO_SLUG}"
log "Next (on the aarch64 VM, after make rpm): GITHUB_REPO=${GITHUB_REPO_SLUG} make publish-github"
