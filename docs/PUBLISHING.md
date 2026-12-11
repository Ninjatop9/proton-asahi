# Publishing the aarch64 RPM for download

## What Origin can and cannot do

This project lives on **Cursor Origin** at
[cursor.com/codebase/elliott-colamarino/proton-asahi](https://cursor.com/codebase/elliott-colamarino/proton-asahi).

- Origin repos are **Private** or **Internal** (team). There is no reliable “public to everyone on the internet” download page for release binaries on Origin yet.
- You can widen Origin access yourself: open the repo page → **Settings** → visibility / access. Cloud agents cannot always change that with their token.
- For a normal “go to GitHub → download the `.rpm`” experience, publish a **public GitHub** repo and attach the RPM to a **GitHub Release**.

## One-time: public GitHub repo

On your Mac (or any machine with a browser):

1. Create an empty **public** repository on GitHub: `Ninjatop9/proton-asahi`
   (github.com → New repository → name `proton-asahi` → Public → Create; do not add a README if you will push an existing tree).
2. Authenticate the GitHub CLI: `gh auth login`
3. Push this code to that public repo:

```bash
git remote remove github 2>/dev/null || true
git remote add github https://github.com/Ninjatop9/proton-asahi.git
git push -u github main
```

## Publish the RPM from the Fedora aarch64 VM

After `make build && make rpm` (or with the staged tarball):

```bash
# in the VM, inside proton-asahi/
git pull
gh auth login          # once
git remote remove github 2>/dev/null || true
git remote add github https://github.com/Ninjatop9/proton-asahi.git
git push -u github main
GITHUB_REPO=Ninjatop9/proton-asahi make publish-github
```

That creates a GitHub Release tagged like `v3.27.2-asahi1` and uploads:

- `dist/protonmail-bridge-*.aarch64.rpm` (if present)
- `dist/protonmail-bridge-*-linux-aarch64.tar.gz`

Anyone can then open:

`https://github.com/Ninjatop9/proton-asahi/releases`

and download the `.rpm` without cloning.

## Install from the release (Asahi laptop)

```bash
# Use the exact asset name from the Releases page, for example:
curl -fsSL -LO \
  "https://github.com/Ninjatop9/proton-asahi/releases/download/v3.27.2-asahi1/protonmail-bridge-3.27.2-1.fc45.aarch64.rpm"
sudo dnf install -y ./protonmail-bridge-*.aarch64.rpm
```

## Optional: Origin visibility for your Cursor team

```bash
origin repo edit --visibility internal   # visible to your Cursor org/team
# or keep:
origin repo edit --visibility private
```

Run that on a machine where **your** Origin login is authenticated (not a limited agent token).
