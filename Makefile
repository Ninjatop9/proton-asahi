# Convenience targets for the Fedora Asahi / aarch64 Proton Mail Bridge port.
.PHONY: deps deps-nogui fetch patch build build-nogui rpm verify push-github publish-github clean help

help:
	@echo "Targets:"
	@echo "  deps         Install GUI build + runtime deps (Fedora dnf)"
	@echo "  deps-nogui   Install CLI-only build deps"
	@echo "  fetch        Clone/update pinned upstream tag into ./upstream"
	@echo "  patch        Apply patches/ onto ./upstream"
	@echo "  build        Full GUI aarch64 build + dist tarball"
	@echo "  build-nogui  CLI-only aarch64 build + dist tarball"
	@echo "  rpm          Build RPM from dist tarball"
	@echo "  verify       Smoke-test staged/installed aarch64 binaries"
	@echo "  push-github  Push source tree to github.com/Ninjatop9/proton-asahi"
	@echo "  publish-github  Upload dist RPM/tarball to a GitHub Release (public download)"
	@echo "  clean        Remove upstream checkout, dist, and rpmbuild trees"

deps:
	./scripts/install-deps.sh build

deps-nogui:
	./scripts/install-deps.sh build-nogui

fetch:
	./scripts/fetch-upstream.sh

patch: fetch
	./scripts/apply-patches.sh

build:
	./scripts/build.sh

build-nogui:
	./scripts/build-nogui.sh

rpm:
	./scripts/package-rpm.sh

verify:
	./scripts/verify-aarch64.sh

push-github:
	./scripts/push-to-github.sh

publish-github:
	./scripts/publish-github-release.sh

clean:
	rm -rf upstream dist rpmbuild
