# How it works: analysis of the official Linux package

This page records what was learned by statically analysing Anthropic's official
`claude-desktop_6.28899.6_amd64.deb` (sha256 `7e381601…0638cf8`, the build listed in the
signed index on 2026-11-28), and how each finding shaped the installer. No part of the
application was modified; all findings come from reading the shipped files.

## 1. Package anatomy

```
claude-desktop_<ver>_<arch>.deb  (ar archive)
├── debian-binary
├── control.tar.xz   control, postinst, postrm
└── data.tar.xz
    ├── usr/bin/claude-desktop -> ../lib/claude-desktop/claude-desktop
    ├── usr/lib/claude-desktop/            Electron app (binary, .pak, app.asar, ...)
    │   ├── chrome-sandbox                 mode 4755 (setuid root)
    │   └── resources/{app.asar, ion-dist.asar, virtiofsd, smol-bin.<arch>.img,
    │                  cowork-linux-helper, chrome-native-host, linux-mime/, gnome-search-provider/}
    └── usr/share/{applications/com.anthropic.Claude.desktop, icons/hicolor/*, doc/, pixmaps/}
```

The payload is an ordinary Electron app under `/usr/lib/claude-desktop` and is not tied to
Debian, so it can be relocated (the installer uses `/opt/claude-desktop` or `~/.local/opt/claude-desktop`).
The `.deb` is parsed in plain shell (`ar` headers are fixed 60-byte records), so binutils is not required.

## 2. Maintainer scripts (what a Debian install does that others miss)

`postinst configure`:

| Action | Relevance off Debian | Installer behaviour |
|---|---|---|
| AppArmor `userns` profile (only if AppArmor ≥ 4.0) | Ubuntu 24.04+ specific | not needed elsewhere; Debian path keeps it |
| Writes apt key + `sources.list.d/claude-desktop.list` + unattended-upgrades snippet | apt only | apt method writes the *same* files with the same marker line, so the package's own scripts adopt them |
| GNOME Shell search provider (`.ini` + D-Bus `.service`) | GNOME only | PKGBUILD installs them; harmless elsewhere |
| `/usr/bin/ccd -> ../lib/claude-desktop/resources/bin/ccd` when shipped | everywhere | recreated (`ccd` link in the bin dir) |
| shared-mime-info for `.mcpb`, `.dxt`, `.skill` | everywhere | recreated + `update-mime-database` |

The signing key embedded in `postinst` (fingerprint `31DD DE24 DDFA B679 F42D 7BD2 BAA9 29FF 1A7E CACE`)
also signs the repository's `InRelease`. That gives a verifiable chain from a pinned key to the
exact `.deb` bytes on any distro, which `install.sh` checks before installing anything.

## 3. Real runtime dependencies

`readelf -d usr/lib/claude-desktop/claude-desktop` (`DT_NEEDED`):

```
libffmpeg.so (bundled)  libglib-2.0  libgobject-2.0  libgio-2.0  libnspr4  libnss3  libnssutil3
libsmime3  libatk-1.0  libatk-bridge-2.0  libcups.so.2  libdbus-1  libcairo  libgtk-3  libpango-1.0
libX11  libXcomposite  libXdamage  libXext  libXfixes  libXrandr  libgbm  libexpat  libxcb
libxkbcommon  libudev  libasound.so.2  libatspi  libm  libgcc_s  libc  ld-linux
```

Finding: **`libasound.so.2` is a hard link-time dependency**, but the control file lists it
only under `Recommends:` (`libasound2t64 | libasound2 | pulseaudio`). With
`--no-install-recommends` on a minimal system, the app fails to start. The installer adds it
explicitly. Likewise `libcups.so.2` is needed but not declared. These per-distro maps live in
`deps_for_family()`, and every install ends with an `ldd` check that names any unresolved library.

## 4. Electron fuses (why the app is repackaged, never patched)

Read from the ELF's fuse sentinel (REA `inspect_electron_fuses`):

| Fuse | State |
|---|---|
| RunAsNode | disabled |
| EnableNodeOptionsEnvironmentVariable | disabled |
| EnableNodeCliInspectArguments | disabled |
| EnableCookieEncryption | enabled |
| EnableEmbeddedAsarIntegrityValidation | enabled (enforced only on macOS/Windows) |
| OnlyLoadAppFromAsar | enabled |

The app is hardened against modification, and modifying it would also break the trust chain
above. So the installer never touches `app.asar` or the binary. It only fixes the environment
around the app.

## 5. Cowork VM hardcodes Debian paths

From `resources/app.asar` (main-process bundle), Cowork's QEMU launcher uses:

```js
qemu      = arch === "arm64" ? "/usr/bin/qemu-system-aarch64" : "/usr/bin/qemu-system-x86_64"
firmware  = arch === "arm64" ? ["/usr/share/AAVMF/AAVMF_CODE.fd"]
                             : ["/usr/share/OVMF/OVMF_CODE_4M.fd", "/usr/share/OVMF/OVMF_CODE.fd"]
virtiofsd = ["/usr/libexec/virtiofsd", "/usr/bin/virtiofsd"]  // then the bundled resources/virtiofsd
```

| Distro | Firmware actually installed at | Result without a fix |
|---|---|---|
| Debian/Ubuntu (`ovmf`) | `/usr/share/OVMF/OVMF_CODE_4M.fd` | works |
| Arch (`edk2-ovmf`) | `/usr/share/edk2/x64/OVMF_CODE.4m.fd` | **Cowork VM cannot boot** |
| Fedora (`edk2-ovmf`) | `/usr/share/edk2/ovmf/OVMF_CODE.fd` + compat `/usr/share/OVMF/OVMF_CODE.fd` | works (second candidate) |
| openSUSE (`qemu-ovmf-x86_64`) | `/usr/share/qemu/ovmf-x86_64-4m-code.bin` | **Cowork VM cannot boot** |

Fix: `fix_cowork()` finds the distro's non-secure-boot CODE volume, classifies it as the
4 MiB or 2 MiB flash layout by size, and symlinks it into the expected Debian path (recording
the link for uninstall). The Arch PKGBUILD ships `/usr/share/OVMF/OVMF_CODE_4M.fd -> ../edk2/x64/OVMF_CODE.4m.fd`,
owned by the package. Until `edk2-ovmf` is installed it simply dangles, which the app treats
as "firmware missing". `virtiofsd` needs no fix: Arch's `/usr/lib/virtiofsd` is not probed,
but the bundled copy is used as a fallback.

## 6. Sandbox

Chromium needs either unprivileged user namespaces or a setuid-root `chrome-sandbox`.
System installs keep `chrome-sandbox` at `root:root 4755` (as the `.deb` does). `--user`
installs can't, so the installer warns when user namespaces are disabled. It never adds `--no-sandbox`.

## 7. Root cause summary

*"The official package is a `.deb`, so Claude Desktop can't be installed on Arch."*

1. **Format:** `.deb` is dpkg's `ar` container, which pacman/rpm can't consume.
2. **Metadata:** dependencies use Debian package names, and one hard dependency (`libasound2`) is only a Recommends.
3. **Lifecycle:** postinst performs Debian/apt/GNOME-specific registration that never happens elsewhere,
   and the apt repo is the only update channel.
4. **Hardcoded paths:** Cowork expects Debian firmware locations.

The payload itself is distro-agnostic. Repackaging it natively for each distro, with verified
provenance, dependency mapping, recreated postinst effects and firmware compat links, fixes all four.
