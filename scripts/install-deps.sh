#!/usr/bin/env bash
# Install Fedora Asahi build/runtime dependencies for Proton Mail Bridge.
set -euo pipefail
# shellcheck source=common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

require_linux
require_cmd sudo
require_cmd dnf

MODE="${1:-all}" # all | runtime | build | build-nogui

runtime_pkgs=(
  libsecret
  gnome-keyring
  libfido2
  libglvnd
  libglvnd-glx
  libEGL
  libxkbcommon
  libxkbcommon-x11
  fontconfig
  dbus
)

build_common_pkgs=(
  golang
  gcc
  gcc-c++
  make
  git
  patch
  file
  pkgconf-pkg-config
  libsecret-devel
  libfido2-devel
  libcbor-devel
  openssl-devel
  libglvnd-devel
)

build_gui_pkgs=(
  cmake
  ninja-build
  mesa-libGL-devel
  mesa-libEGL-devel
  # Prefer Qt 6.8.x when available; Fedora may ship a nearby 6.x.
  qt6-qtbase-devel
  qt6-qtdeclarative-devel
  qt6-qtwayland-devel
  qt6-qtsvg-devel
  qt6-qttools
  qt6-qtwayland
  libicu
  libicu-devel
  # vcpkg builds openssl:arm64-linux for grpc/sentry; needs a full Perl + kernel headers.
  perl
  perl-FindBin
  perl-IPC-Cmd
  perl-core
  kernel-headers
  diffutils
)

case "${MODE}" in
  runtime)
    log "Installing runtime packages"
    sudo dnf install -y "${runtime_pkgs[@]}"
    ;;
  build-nogui)
    log "Installing CLI build packages"
    sudo dnf install -y "${runtime_pkgs[@]}" "${build_common_pkgs[@]}"
    ;;
  build|all)
    log "Installing GUI + CLI build packages"
    sudo dnf install -y "${runtime_pkgs[@]}" "${build_common_pkgs[@]}" "${build_gui_pkgs[@]}"
    ;;
  *)
    die "Usage: $0 [all|runtime|build|build-nogui]"
    ;;
esac

log "Dependency install complete (${MODE})"
