#!/usr/bin/env bash
# Shared helpers for Asahi / aarch64 Proton Mail Bridge packaging scripts.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "${ROOT_DIR}/VERSION")"
UPSTREAM_TAG="$(tr -d '[:space:]' < "${ROOT_DIR}/UPSTREAM_TAG")"
UPSTREAM_DIR="${ROOT_DIR}/upstream"
DIST_DIR="${ROOT_DIR}/dist"
PACKAGE_NAME="protonmail-bridge"
TARBALL_NAME="${PACKAGE_NAME}-${VERSION}-linux-aarch64.tar.gz"
UPSTREAM_REPO_URL="${UPSTREAM_REPO_URL:-https://github.com/ProtonMail/proton-bridge.git}"

log() {
  printf '[%s] %s\n' "$(date -u +%H:%M:%S)" "$*"
}

die() {
  printf 'ERROR: %s\n' "$*" >&2
  exit 1
}

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || die "Missing required command: $1"
}

require_aarch64() {
  local arch
  arch="$(uname -m)"
  if [[ "${arch}" != "aarch64" && "${arch}" != "arm64" ]]; then
    die "This port targets aarch64 (Asahi / Apple silicon). Current arch: ${arch}"
  fi
}

require_linux() {
  [[ "$(uname -s)" == "Linux" ]] || die "Linux is required (Fedora Asahi Remix)."
}
