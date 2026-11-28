# claude-desktop-anywhere

Install the **official Claude Desktop app** on any Linux distribution, macOS or Windows with one command.

Anthropic publishes Claude Desktop for Windows, macOS, and as a `.deb` for Debian/Ubuntu.
This project turns that `.deb` into a native install on **every other glibc Linux distro**
(Arch, Fedora, RHEL, openSUSE, Void, Gentoo, immutable distros, and more), and wraps the
official Windows and macOS channels so the same instructions work everywhere.

> **Unofficial.** This is a community installer, not an Anthropic product. It never re-hosts
> or modifies the app: every byte is downloaded from Anthropic's servers and verified
> before it is installed.

## Install

**Linux and macOS**

```bash
curl -fsSL https://raw.githubusercontent.com/iemafzalhassan/claude-desktop-anywhere/main/install.sh | bash
```

**Windows 10/11** (PowerShell)

```powershell
irm https://raw.githubusercontent.com/iemafzalhassan/claude-desktop-anywhere/main/install.ps1 | iex
```

Then launch **Claude** from your app menu (or run `claude-desktop` on Linux).

### Common options (Linux/macOS)

```bash
# pass options after `bash -s --`
curl -fsSL https://raw.githubusercontent.com/iemafzalhassan/claude-desktop-anywhere/main/install.sh | bash -s -- --with-cowork

--user           install for the current user only, no root (~/.local)
--with-cowork    also install QEMU + UEFI firmware for Cowork's local VM
--no-deps        don't install distro packages
--version V      install a specific release
--deb FILE       use a .deb you already downloaded (still verified against Anthropic's signed index)
--method M       force a method: apt | pacman-repo | pacman-build | generic (Linux), brew | direct (macOS)
--dry-run        show what would happen
```

### Update, remove, status

```bash
claude-desktop-anywhere update
claude-desktop-anywhere status
claude-desktop-anywhere uninstall      # keeps your settings in ~/.config/Claude
```

Windows: `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/iemafzalhassan/claude-desktop-anywhere/main/install.ps1))) -Action update` (or `uninstall`, `status`).

## What it does on each platform

| Platform | Method | Updates |
|---|---|---|
| Debian, Ubuntu, Mint, Pop!_OS, elementary, Zorin, Kali, ChromeOS Linux, WSL | Adds **Anthropic's official apt repository** and installs with `apt` | `apt upgrade` |
| Arch, Manjaro, EndeavourOS, CachyOS, Garuda, Omarchy, Artix | Uses `claude-desktop` from your pacman repos if one has it; otherwise **builds a native pacman package** from the verified `.deb` | `claude-desktop-anywhere update` (runs your system upgrade only when a new version exists, through `omarchy update` on Omarchy) |
| Fedora, RHEL, Rocky, Alma, CentOS Stream, Nobara | Installs dependencies with `dnf`, unpacks the app to `/opt/claude-desktop` | `claude-desktop-anywhere update` |
| openSUSE Tumbleweed / Leap, SLE | `zypper` dependencies + `/opt/claude-desktop` | `claude-desktop-anywhere update` |
| Void (glibc), Gentoo, Solus, others | Best-effort dependencies + `/opt/claude-desktop`, then a shared-library check | `claude-desktop-anywhere update` |
| Fedora Silverblue/Kinoite, Bazzite, Aurora, SteamOS, MicroOS | No OS packages touched: `/opt` + `/usr/local`, or `--user` | `claude-desktop-anywhere update` |
| macOS 13+ (Intel & Apple Silicon) | Homebrew cask `claude`, or the official release feed with signature + notarization checks | the app updates itself |
| Windows 10 2004+ / 11 (x64 & ARM64) | `winget install Anthropic.Claude`, or the official MSIX with an Authenticode check | the app updates itself / winget |

CPU: x86_64 and aarch64/arm64 everywhere Anthropic ships builds.

**Not supported:** musl-based systems (Alpine, Void-musl) and NixOS can't run the prebuilt glibc
Electron binary directly. Use [distrobox](https://distrobox.it) with an Ubuntu image and run the installer inside it.

## How downloads are verified (Linux)

```
pinned OpenPGP key 31DD DE24 DDFA B679 F42D  7BD2 BAA9 29FF 1A7E CACE  (same key Anthropic's .deb pins)
  └─ verifies  dists/stable/InRelease  (signature + Valid-Until freshness)
       └─ lists the SHA-256 of  main/binary-<arch>/Packages   (fetched by-hash)
            └─ lists the SHA-256 of  claude-desktop_<version>_<arch>.deb
                 └─ only then is the .deb unpacked and installed
```

Any mismatch aborts the install. macOS checks `codesign --verify --deep --strict`, the
`Developer ID Application: Anthropic` signer and Gatekeeper notarization. Windows checks the
MSIX Authenticode signature, and `Add-AppxPackage` enforces it again.

## Why a plain `.deb` doesn't work elsewhere, and what this fixes

See **[docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md)** for the full analysis. In short:

* **Package format & names:** pacman/dnf/zypper can't read `.deb`, and the Debian dependency
  names (`libgtk-3-0`, `libnss3`, ...) don't exist on other distros. The installer maps the binary's
  real ELF `DT_NEEDED` libraries to each distro's packages, then proves the mapping with `ldd`.
* **A hidden hard dependency:** `libasound.so.2` is required by the binary but only *Recommended*
  by the `.deb`, so `--no-install-recommends` installs produce an app that won't start. Handled.
* **The Debian postinst doesn't run elsewhere:** MIME types (`.mcpb`, `.dxt`, `.skill`), the
  `claude://` sign-in handler, the `ccd` launcher and the setuid `chrome-sandbox` are recreated natively.
* **Cowork's VM breaks outside Debian:** the app looks for UEFI firmware only at Debian paths
  (`/usr/share/OVMF/OVMF_CODE_4M.fd`). The installer links your distro's firmware there
  (`claude-desktop-anywhere fix-cowork`).

## Arch Linux PKGBUILD

[`packaging/arch/PKGBUILD`](packaging/arch/PKGBUILD) is regenerated weekly from Anthropic's signed index
(see `.github/workflows/pkgbuild.yml`), so you can also build it yourself:

```bash
git clone https://github.com/iemafzalhassan/claude-desktop-anywhere
cd claude-desktop-anywhere/packaging/arch && makepkg -si
```

## Releases

Each new Claude Desktop version found in Anthropic's signed index gets a
[GitHub release](https://github.com/iemafzalhassan/claude-desktop-anywhere/releases), checked weekly.
A release carries the installer scripts, the pinned `PKGBUILD`, `SHA256SUMS` and the official `.deb` hashes.
The app itself is never attached: it is always downloaded from Anthropic and verified at install time.

## Uninstalling cleanly

`claude-desktop-anywhere uninstall` removes exactly what it installed (the package, or the files listed in its manifest),
plus any firmware links it created. Your account data stays in `~/.config/Claude`
(Linux), `~/Library/Application Support/Claude` (macOS) or `%APPDATA%\Claude` (Windows).

## Contributing

Bug reports with `install.sh --dry-run` output and `/etc/os-release` are the most useful.
CI installs and uninstalls the app in Ubuntu, Debian, Arch, Fedora, Rocky, openSUSE (x86_64 and arm64), macOS and Windows on every code change, and monthly.

## License

The scripts are MIT licensed. **Claude Desktop is proprietary software © Anthropic PBC**. It is not
included in this repository, and your use of it is governed by Anthropic's terms. "Claude" and
"Anthropic" are trademarks of Anthropic PBC. This project is not affiliated with or endorsed by Anthropic.
