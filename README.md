# Proton Mail Bridge for Fedora Asahi (aarch64)

Packaging overlay that builds **native ARM64** [Proton Mail Bridge](https://github.com/ProtonMail/proton-bridge) for **Fedora Asahi Remix** on Apple silicon. Develop/test in a **Fedora aarch64 VM on an M-series Mac**, then install the same RPM on the Asahi laptop (see [docs/TESTING.md](docs/TESTING.md)).

Official Linux Bridge packages are **x86_64 only**. Proton documents ARM support for Apple silicon **macOS**, not Linux ARM. A naïve source build on Asahi works until the built-in updater downloads an official Linux update and replaces your binary with x86_64 (`exec format error`). This project:

1. Builds Bridge for `aarch64` (GUI by default, CLI fallback)
2. Patches Qt/vcpkg so the GUI can fetch `arm64-linux` deps
3. **Disables the Linux updater at compile time** and skips launching anything from the updates folder on `linux/arm64`
4. Packages an RPM plus a systemd user unit for always-on mail

Pinned upstream: see [`VERSION`](VERSION) / [`UPSTREAM_TAG`](UPSTREAM_TAG) (currently Bridge **3.27.2**).

## GitHub (public source + RPM downloads)

Public mirror: [github.com/Ninjatop9/proton-asahi](https://github.com/Ninjatop9/proton-asahi)

```bash
gh auth login
make push-github         # publish this source tree to GitHub
make rpm                 # on Fedora aarch64 after make build
GITHUB_REPO=Ninjatop9/proton-asahi make publish-github   # attach RPM to a Release
```

See [docs/PUBLISHING.md](docs/PUBLISHING.md).

## Requirements

- Fedora Asahi Remix (or close Fedora aarch64) on Apple silicon
- Proton Mail paid plan that includes Bridge
- A secret-service keyring (`gnome-keyring` recommended)
- For GUI builds: Qt 6 development packages (upstream documents Qt **6.8.2**; nearby Fedora Qt 6.x is the practical Asahi path)

## Quick start (Fedora aarch64 VM or Asahi)

Prefer proving the CLI build first inside your aarch64 VM ([docs/TESTING.md](docs/TESTING.md)):

```bash
git clone https://github.com/Ninjatop9/proton-asahi.git && cd proton-asahi
uname -m                 # must be aarch64
make deps-nogui && make build-nogui && make verify
```

Full GUI + RPM:

```bash
make deps          # sudo dnf install build + runtime packages
make build         # fetch upstream, apply patches, build GUI (long first time)
make rpm           # optional: produce an RPM under dist/
make verify
```

Install the RPM:

```bash
sudo dnf install ./dist/protonmail-bridge-*.aarch64.rpm
```

Or run the staged binaries without RPM:

```bash
./dist/protonmail-bridge/proton-bridge
```

### First login

1. Unlock your session keyring (log into GNOME/KDE normally so `gnome-keyring` provides `org.freedesktop.secrets`).
2. Start Bridge: `protonmail-bridge` (GUI) or `protonmail-bridge --cli`.
3. Log in with your Proton account.
4. Copy the Bridge **IMAP/SMTP** host, ports, and **Bridge password** (not your Proton password) into Thunderbird / Evolution / etc.
5. Optional always-on mode after login:

```bash
systemctl --user daemon-reload
systemctl --user enable --now protonmail-bridge.service
```

Clear any previously downloaded official updates (important if you tried Bridge before):

```bash
rm -rf ~/.local/share/protonmail/bridge-v3/updates
```

## CLI-only fallback

If Qt/vcpkg GUI build is too heavy or Qt 6 devel is unavailable:

```bash
make deps-nogui
make build-nogui
# then: ./dist/protonmail-bridge/proton-bridge --cli
```

Use `--noninteractive` (or the systemd unit) after you have logged in once via `--cli`.

## What the patches do

| Patch | Purpose |
|-------|---------|
| [`patches/0001-vcpkg-arm64-linux.patch`](patches/0001-vcpkg-arm64-linux.patch) | Teach `bridge-gui/build.sh` to install `sentry-native:arm64-linux` / `grpc:arm64-linux` on aarch64 |
| [`patches/0002-disable-updater.patch`](patches/0002-disable-updater.patch) | Runtime no-op for updater downloads/installs on `linux/arm64` + launcher never prefers `~/.local/share/.../updates` |
| [`patches/0003-deploy-linux-fedora-lib64-icu.patch`](patches/0003-deploy-linux-fedora-lib64-icu.patch) | Fedora/Asahi GUI deploy: search `/usr/lib64`, resolve ICU without hardcoded `.so.73`, optional private Qt libs |

Official Linux version manifests are under an `x86` path. Without these patches, “success” is temporary.

## Layout

```
patches/          Asahi-specific diffs against the pinned upstream tag
packaging/        RPM spec, desktop entry, wrapper, systemd user unit, icon
scripts/          fetch, patch, dependency install, build, rpm helpers
upstream/         git checkout (created by scripts; not committed)
dist/             staged app tree + tarball + RPMs (not committed)
```

## M1 Pro notes

- Bridge is not GPU-bound; Asahi GPU status does not block IMAP/SMTP.
- First sync stores mail under `~/.local/share/protonmail/bridge-v3` — keep that on internal SSD; size scales with mailbox size.
- Memory use should stay under ~2 GB; M1 Pro is comfortable.
- Prefer this native build over running the official x86_64 RPM under FEX.

## Upgrading

Autoupdate is intentionally off. To move to a newer Bridge:

1. Bump [`VERSION`](VERSION) and [`UPSTREAM_TAG`](UPSTREAM_TAG)
2. Refresh patches if upstream hunks changed (`make fetch && make patch`)
3. `make build && make rpm` and reinstall

## On-device verification checklist

1. `uname -m` prints `aarch64`
2. `file /usr/lib/protonmail/bridge/proton-bridge` shows ARM aarch64
3. GUI (or `--cli`) login works; IMAP/SMTP settings appear
4. Thunderbird connects using the **Bridge** password
5. After reboot / `systemctl --user restart protonmail-bridge.service`, Bridge still starts
6. `~/.local/share/protonmail/bridge-v3/updates/` does **not** gain an x86_64 `proton-bridge` binary

## License

Upstream Proton Mail Bridge is GPLv3 — see the `LICENSE` file shipped inside each build artifact. Scripts and packaging in this repository are provided under the same GPLv3 terms for convenience when distributed together.

This is an **unofficial** community packaging port, not an official Proton product.
