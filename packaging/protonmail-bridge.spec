%global short_name protonmail
%global full_name %{short_name}-bridge
%global debug_package %{nil}

Name:           protonmail-bridge
Version:        %{?bridge_version}%{!?bridge_version:3.27.2}
Release:        1%{?dist}
Summary:        Proton Mail Bridge for Linux (aarch64 / Fedora Asahi)

License:        GPLv3+
URL:            https://proton.me/mail/bridge
Source0:        %{?bridge_tarball}%{!?bridge_tarball:%{name}-%{version}-linux-aarch64.tar.gz}
Source1:        protonmail-bridge
Source2:        protonmail-bridge.desktop
Source3:        protonmail-bridge.service
Source4:        protonmail-bridge.svg

ExclusiveArch:  aarch64

Requires:       libsecret
Requires:       libfido2
Requires:       libglvnd
Requires:       libglvnd-glx
Requires:       libEGL
Requires:       libgcc
Requires:       libstdc++
Requires:       glibc
Requires:       fontconfig
Requires:       dbus
Recommends:     gnome-keyring

Requires(post): gtk-update-icon-cache
Requires(postun): gtk-update-icon-cache

%description
Unofficial aarch64 build of Proton Mail Bridge for Fedora Asahi Remix on
Apple silicon (for example M1 Pro). Official Linux packages are x86_64-only;
this package builds native ARM64 binaries and disables Proton's Linux
autoupdater, which would otherwise download an x86_64 binary and break the
install with "exec format error".

Upgrade by rebuilding and reinstalling this package when a new upstream Bridge
tag is pinned. Bugs in Bridge itself belong upstream; packaging issues belong
in this project's issue tracker.

%prep
%setup -q -n %{name}

%install
rm -rf %{buildroot}

install -d %{buildroot}/usr/lib/%{short_name}/bridge
install -d %{buildroot}%{_bindir}
install -d %{buildroot}%{_datadir}/applications
install -d %{buildroot}%{_datadir}/icons/hicolor/scalable/apps
install -d %{buildroot}%{_datadir}/doc/%{name}
install -d %{buildroot}%{_userunitdir}

# Application payload from the staged tarball.
cp -a * %{buildroot}/usr/lib/%{short_name}/bridge/

# Launcher wrapper on PATH.
install -m 0755 %{SOURCE1} %{buildroot}%{_bindir}/%{full_name}

# Desktop entry and icon (prefer staged upstream logo when present).
install -m 0644 %{SOURCE2} %{buildroot}%{_datadir}/applications/%{full_name}.desktop
if [ -f logo.svg ]; then
  install -m 0644 logo.svg %{buildroot}%{_datadir}/icons/hicolor/scalable/apps/%{full_name}.svg
else
  install -m 0644 %{SOURCE4} %{buildroot}%{_datadir}/icons/hicolor/scalable/apps/%{full_name}.svg
fi

# Docs from upstream stage when present.
if [ -f LICENSE ]; then
  install -m 0644 LICENSE %{buildroot}%{_datadir}/doc/%{name}/LICENSE
fi
if [ -f Changelog.md ]; then
  install -m 0644 Changelog.md %{buildroot}%{_datadir}/doc/%{name}/Changelog.md
fi
if [ -f ASAHI_README.txt ]; then
  install -m 0644 ASAHI_README.txt %{buildroot}%{_datadir}/doc/%{name}/ASAHI_README.txt
fi

# systemd user unit for always-on Bridge after login.
install -m 0644 %{SOURCE3} %{buildroot}%{_userunitdir}/%{full_name}.service

%post
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -f -t %{_datadir}/icons/hicolor >/dev/null 2>&1 || :
fi
echo "Enable always-on Bridge with: systemctl --user enable --now %{full_name}.service"

%postun
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -f -t %{_datadir}/icons/hicolor >/dev/null 2>&1 || :
fi

%files
%{_bindir}/%{full_name}
/usr/lib/%{short_name}/bridge
%{_datadir}/applications/%{full_name}.desktop
%{_userunitdir}/%{full_name}.service
%{_datadir}/doc/%{name}
%{_datadir}/icons/hicolor/scalable/apps/%{full_name}.svg

%changelog
* Fri Dec 11 2026 Asahi Port <asahi-bridge@localhost> - 3.27.2-1
- Initial aarch64 Fedora Asahi packaging overlay for Proton Mail Bridge 3.27.2
- Disable Linux autoupdater (official updates are x86_64-only)
- Add ARM64 Qt/vcpkg build support and systemd user unit
