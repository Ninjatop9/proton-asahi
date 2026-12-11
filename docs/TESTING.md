# Testing on a Fedora aarch64 VM (Apple silicon Mac)

Use this when developing on a **MacBook (M1/M2/…)** under macOS and validating the Asahi port inside a **native Fedora aarch64 VM**, before copying artifacts to a laptop running **Fedora Asahi Remix**.

This cloud agent cannot drive your Mac VM. You run the build on the VM; paste failures back here and we fix the packaging/patches.

## Recommended layout

| Machine | Role |
|---------|------|
| MacBook 14″ M1 Pro (macOS) | Host: UTM / Virtualization.framework Fedora **aarch64** guest |
| Fedora aarch64 VM | Build + smoke-test Bridge (same CPU arch as Asahi) |
| Asahi Linux laptop | Final install target (RPM or staged `dist/`) |

Do **not** use an x86_64 Fedora VM. The port refuses non-aarch64 hosts on purpose.

## VM setup (macOS host)

1. Create a Fedora Workstation (or Server) **aarch64** VM — UTM “Virtualize” (not Emulate) so it stays native ARM.
2. Give it ≥4 CPU cores and ≥8 GB RAM if you plan a **GUI** build (vcpkg + Qt is heavy). CLI-only is lighter.
3. Install git and clone this repo inside the guest (shared folder or `git clone`).

```bash
sudo dnf install -y git
git clone <this-repo-url>
cd <this-repo>
uname -m   # must print aarch64
```

## Fast path: prove the port (CLI)

Do this first. It validates Go/CGO, the updater-disable patch, and aarch64 ELF output without waiting on Qt/vcpkg.

```bash
make deps-nogui
make build-nogui
make verify
```

Expected: `scripts/verify-aarch64.sh` reports PASS for `proton-bridge` / `bridge` as ARM aarch64, and that the linux/arm64 updater disable is present.

Interactive login test (needs a keyring):

```bash
sudo dnf install -y gnome-keyring libsecret
# On a graphical session, keyring usually starts with the desktop.
# On a headless/server VM, start a user session secrets daemon first, then:
./dist/protonmail-bridge/proton-bridge --cli
```

Inside the CLI: `login`, then `info` for IMAP/SMTP settings. Use the **Bridge password**, not your Proton password, in a mail client.

## Full path: GUI build + RPM

```bash
make deps
make build          # long: vcpkg pulls grpc/sentry for arm64-linux
make rpm            # needs rpmbuild: sudo dnf install -y rpm-build
make verify
sudo dnf install -y ./dist/protonmail-bridge-*.aarch64.rpm
```

If vcpkg dies on `openssl:arm64-linux` in a few seconds, install Perl + headers and retry:

```bash
sudo dnf install -y perl perl-FindBin perl-IPC-Cmd perl-core kernel-headers diffutils
ls upstream/extern/vcpkg/buildtrees/openssl/*err* 2>/dev/null
make build
```

Then launch `protonmail-bridge` from the app menu or PATH.

## Always-on service

After a successful login once:

```bash
rm -rf ~/.local/share/protonmail/bridge-v3/updates
systemctl --user daemon-reload
systemctl --user enable --now protonmail-bridge.service
systemctl --user status protonmail-bridge.service
```

## Copy to the Asahi laptop

From the VM (or Mac host, if the RPM was shared out):

```bash
# on Asahi:
sudo dnf install -y ./protonmail-bridge-*.aarch64.rpm
rm -rf ~/.local/share/protonmail/bridge-v3/updates
make verify   # if you also cloned the repo; or run scripts/verify-aarch64.sh /usr/lib/protonmail/bridge
```

Asahi and the Fedora aarch64 VM share the same architecture, so a VM-built RPM is the intended artifact for the Asahi machine.

## What to paste back when something fails

1. `uname -a` and `cat /etc/os-release`
2. The exact command you ran (`make build-nogui`, `make build`, …)
3. The last ~80 lines of the log
4. `file dist/protonmail-bridge/*` (if the build produced binaries)
5. Whether you are in a graphical session (`echo $XDG_SESSION_TYPE`) for keyring issues

## Success criteria

- [ ] `uname -m` → `aarch64` in the VM
- [ ] `make build-nogui` (and ideally `make build`) completes
- [ ] `make verify` exits 0
- [ ] Binaries are ARM aarch64, not x86-64
- [ ] Login works with keyring; Thunderbird can sync
- [ ] After restart, no x86_64 binary appears under `~/.local/share/protonmail/bridge-v3/updates/`
- [ ] Same RPM installs and runs on the Asahi laptop
