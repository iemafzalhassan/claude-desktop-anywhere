#!/usr/bin/env bash
# claude-desktop-anywhere: an unofficial installer for the OFFICIAL Claude Desktop app.
#
#   Linux : any glibc distro (Debian/Ubuntu, Arch, Fedora/RHEL, openSUSE, Void,
#           Gentoo, immutable distros, ...), x86_64 and aarch64
#   macOS : Homebrew cask, or the official release feed
#   Windows: see install.ps1
#
# Nothing is re-hosted. Every byte comes from Anthropic's servers and is verified
# before it is installed:
#   Linux : OpenPGP-signed apt index (pinned key) -> SHA-256 of the Packages index
#           -> SHA-256 of the .deb. Then repackaged natively for your distro.
#   macOS : codesign + Gatekeeper (notarization) + Anthropic signer check.
#
# Usage:  install.sh [COMMAND] [OPTIONS]        (run with --help for details)
#         curl -fsSL https://raw.githubusercontent.com/iemafzalhassan/claude-desktop-anywhere/main/install.sh | bash
#
# SPDX-License-Identifier: MIT
# https://github.com/iemafzalhassan/claude-desktop-anywhere
#
# NOTE: keep this file bash 3.2 compatible (macOS /bin/bash): no associative
# arrays, no ${var,,}, no mapfile, and guard empty arrays under `set -u`.

set -euo pipefail

readonly TOOL=claude-desktop-anywhere
readonly TOOL_VERSION=1.1.0
readonly REPO_URL="https://github.com/iemafzalhassan/claude-desktop-anywhere"
readonly RAW_URL="https://raw.githubusercontent.com/iemafzalhassan/claude-desktop-anywhere/main/install.sh"
readonly APT_BASE="https://downloads.claude.ai/claude-desktop/apt/stable"
readonly MAC_FEED="https://downloads.claude.ai/releases/darwin/universal/RELEASES.json"
readonly MAC_URL_PREFIX="https://downloads.claude.ai/releases/darwin/universal/"

# Anthropic Claude Code Release Signing <security@anthropic.com>
# Copied byte-for-byte from the postinst of Anthropic's own claude-desktop .deb,
# which pins the same key for its apt repository. The fingerprint is checked
# after import, so a tampered block below cannot silently change trust.
readonly KEY_FPR="31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE"
readonly ANTHROPIC_KEY='-----BEGIN PGP PUBLIC KEY BLOCK-----

mQINBGnK73ABEACnbytJXkjweYrwIr0aLEFRlH+C0nF44KxFc7gQmJ6PjSPMGZAD
dxZcaixU7zZl8WxEpVO0wLmIH8cf2zGOdyuZg1Yaugk1vHb2b8WBhAGCQJdPgB8W
XquedepEYtk56uP/gCoTjJDUZluEGBHnlnuujSJ4orxEdhSykEoAUfJZGEILPpMd
bphFt/Sn+Eb/TxM5jpKPdwnv8AShNF/1mZU1fWTQq9tRKJUakZj04gdaDFElQXak
CtTij+GT6yoYCARSHwGO+PC/Pr6q4tc+D7LRjxSBvUWDoFSmlqb/PJ1hj9D/7I2O
e4XXniAPWMR56KvxHlzOzrNQdJujbJdSkCwh1ZijkSd3y8ayW5WYUTGdRab99NUw
agzlabe/VVF6kzJ0Scn5q3PihB2Y9Bwo0CKnkYk7a7KT77EWv0Kkq+VHmOtqX3a2
hhX+b6a6ve9rzJ1qZYGj+obv/C3Sx1LzUjAfqVy7RJDf2uAoP5t2g8u/TkSpUxhM
VEjZBkSxYZhMyzQM6t8IgkUfnSrIPTHixbDWARZ4beMOBjxyPZK1nP7OOrNR3TkK
JtwLMQAabURCDnL0PjS0iwBTU4jtumBD1XSULyWuoTvMljrpQr1nV1oDyOt0OLqa
KA2McWtd9PdXhC8y2EIg7TmrTlJLfHYbdmkiCYj4J49Q8HWkN/6WE+RTUwARAQAB
tD5BbnRocm9waWMgQ2xhdWRlIENvZGUgUmVsZWFzZSBTaWduaW5nIDxzZWN1cml0
eUBhbnRocm9waWMuY29tPokCUQQTAQoAOxYhBDHd3iTd+rZ59C170rqpKf8afsrO
BQJpyu9wAhsPBQsJCAcCAiICBhUKCQgLAgQWAgMBAh4HAheAAAoJELqpKf8afsrO
l5IP/2I8X1dFy5xYczWB/coIxGjuzS/V6ByZGZZEJsbr04pmuHiFUykJqPGWGQ6q
U0YF5iEwvEkaagS5m7DzhSEf3FM3Cgafax/6d70tar9Vr1D+w6uPfxetu7u/WYJp
aolIsdh5fTrBh9zSM1Njl8FM8wG8CwZQjS33Oa7d8cwRkgdUWbt6LXgz+cTQNuBn
BgW6Ks7oZFI25dfu0ojDR+aDFJg4+4wZoyDLPvJz1SIrJ5WFGs67zsx9SfS3yZnf
XKmBe+f0dUy+GJ2nFZrXFf99+c0dPEHYO8DCeAHZizjkFrdYtUHdDU0YDYEGkLJa
bE+pgcpkHf5EvsZzHsyDbl95W/eh7pcXMbwkN+W4CBYUE9X4uHhqzWaC5yAVRWUA
1BJ9V4LjZfHPLEJt0I3TxzXiEg9/BVeaTYq9RjaxIFo9Nfk158HqJY6SA5jslBlx
Gv/No8u+xVcze2UJyGVfEIUfm92+0UAIkny3+5cuVV0ICzJxXlXj0CnLM9Lt50wE
p3suVwuBEviCbZ08eAH1Ht8gbBdSsiOkIU8CX3v/scwHHx5q0+NBL6xLrQObg13a
tRXBlKObfElkPN3lTUbUnJOW4U8uSjH8VRP+AujKWMDFe7x0zCs+iYY1mTOvbrTS
9n3CmZUmbynZ+E/QWNENpW/pDNZdWFy43PASmML5FHu4m9Sn
=oqMI
-----END PGP PUBLIC KEY BLOCK-----'

# ----------------------------------------------------------------------------
# output helpers
# ----------------------------------------------------------------------------
if [ -t 2 ]; then
  C_B=$'\033[1m' C_BLUE=$'\033[1;34m' C_YEL=$'\033[1;33m' C_RED=$'\033[1;31m' C_GRN=$'\033[1;32m' C_0=$'\033[0m'
else
  C_B='' C_BLUE='' C_YEL='' C_RED='' C_GRN='' C_0=''
fi
say()  { printf '%s==>%s %s%s%s\n' "$C_BLUE" "$C_0" "$C_B" "$*" "$C_0" >&2; }
info() { printf '    %s\n' "$*" >&2; }
ok()   { printf '%s ok%s %s\n' "$C_GRN" "$C_0" "$*" >&2; }
warn() { printf '%swarning:%s %s\n' "$C_YEL" "$C_0" "$*" >&2; }
die()  { printf '%serror:%s %s\n' "$C_RED" "$C_0" "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
need() { have "$1" || die "required command not found: $1${2:+ ($2)}"; }

usage() {
  cat <<EOF
$TOOL $TOOL_VERSION: install the official Claude Desktop app on Linux and macOS.

Usage: install.sh [COMMAND] [OPTIONS]

Commands:
  install            Install Claude Desktop (default)
  update             Upgrade to the newest release
  uninstall          Remove Claude Desktop (your ~/.config/Claude data is kept)
  status             Show what is installed and the newest available version
  verify             Download and verify the release without installing
  fix-cowork         (Re)create UEFI firmware links the Cowork VM expects (Linux)
  emit-pkgbuild DIR  Write an Arch PKGBUILD for the newest release into DIR

Options:
  --method M         Linux: auto | apt | pacman-repo | pacman-build | generic
                     macOS: auto | brew | direct
  --user             Install for the current user only, no root (~/.local)
  --with-cowork      Also install QEMU + UEFI firmware for Cowork's local VM
  --no-deps          Do not install distro dependencies
  --version V        Install a specific release instead of the newest
  --deb PATH         Use an already-downloaded .deb (still verified against
                     Anthropic's signed index; rejected if it does not match)
  --dry-run          Show the detected platform and plan, change nothing
  -h, --help         Show this help

One-liners:
  curl -fsSL $RAW_URL | bash
  curl -fsSL $RAW_URL | bash -s -- --user --with-cowork

$REPO_URL
EOF
}

# ----------------------------------------------------------------------------
# arguments
# ----------------------------------------------------------------------------
CMD=install METHOD=auto USER_MODE=0 DEPS=1 COWORK=0 PIN_VERSION="" LOCAL_DEB="" DRY_RUN=0 EMIT_DIR=""
while [ $# -gt 0 ]; do
  case "$1" in
    install|update|upgrade|uninstall|remove|status|verify|fix-cowork)
      CMD=$1; [ "$CMD" = upgrade ] && CMD=update; [ "$CMD" = remove ] && CMD=uninstall ;;
    emit-pkgbuild) CMD=$1; EMIT_DIR=${2:?emit-pkgbuild needs a directory}; shift ;;
    --method) METHOD=${2:?--method needs a value}; shift ;;
    --method=*) METHOD=${1#*=} ;;
    --user) USER_MODE=1 ;;
    --with-cowork) COWORK=1 ;;
    --no-deps) DEPS=0 ;;
    --version) PIN_VERSION=${2:?--version needs a value}; shift ;;
    --version=*) PIN_VERSION=${1#*=} ;;
    --deb) LOCAL_DEB=${2:?--deb needs a path}; shift ;;
    --deb=*) LOCAL_DEB=${1#*=} ;;
    --dry-run) DRY_RUN=1 ;;
    -y|--yes) ;;  # accepted for scripts; this installer never prompts
    -h|--help) usage; exit 0 ;;
    -V|--installer-version) echo "$TOOL $TOOL_VERSION"; exit 0 ;;
    *) die "unknown argument: $1 (see --help)" ;;
  esac
  shift
done
case "$PIN_VERSION" in ''|[0-9]*) ;; *) die "invalid --version: $PIN_VERSION" ;; esac
case "$PIN_VERSION" in *[!0-9.]*) die "invalid --version: $PIN_VERSION" ;; esac

WORK=$(mktemp -d "${TMPDIR:-/tmp}/$TOOL.XXXXXX")
BUILD_USER=""
remove_build_user() {
  if [ -n "$BUILD_USER" ]; then
    pkill -KILL -u "$BUILD_USER" 2>/dev/null || true
    userdel "$BUILD_USER" 2>/dev/null || true
    BUILD_USER=""
  fi
}
trap 'remove_build_user; rm -rf "$WORK"' EXIT

# ----------------------------------------------------------------------------
# generic helpers
# ----------------------------------------------------------------------------
as_root() {
  if [ "$(id -u)" -eq 0 ]; then "$@"
  elif have sudo; then sudo "$@"
  elif have doas; then doas "$@"
  else die "root is required for: $* (install sudo/doas, or rerun with --user)"
  fi
}
# P: privileged in system mode, plain in --user mode
P() { if [ "$USER_MODE" = 1 ]; then "$@"; else as_root "$@"; fi; }

fetch() {  # fetch URL DEST [progress]
  if have curl; then
    if [ "${3:-}" = progress ] && [ -t 2 ]; then
      curl -fL --proto '=https' --tlsv1.2 --retry 3 --progress-bar -o "$2" "$1"
    else
      curl -fsSL --proto '=https' --tlsv1.2 --retry 3 -o "$2" "$1"
    fi
  elif have wget; then
    wget -q --https-only --tries=3 -O "$2" "$1"
  else
    die "curl or wget is required"
  fi
}

sha256_of() {
  if have sha256sum; then sha256sum "$1" | cut -d' ' -f1
  else shasum -a 256 "$1" | cut -d' ' -f1
  fi
}

version_ge() { [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -n1)" = "$2" ]; }

# ----------------------------------------------------------------------------
# platform detection
# ----------------------------------------------------------------------------
OS=$(uname -s)
case "$(uname -m)" in
  x86_64|amd64) DEB_ARCH=amd64 ;;
  aarch64|arm64) DEB_ARCH=arm64 ;;
  *) die "unsupported CPU architecture: $(uname -m) (Claude Desktop ships x86_64 and arm64)" ;;
esac

DISTRO_ID=unknown DISTRO_LIKE="" DISTRO_NAME=Linux FAMILY=unknown IMMUTABLE=0
detect_linux() {
  if [ -r /etc/os-release ]; then
    eval "$(
      # shellcheck disable=SC1091
      . /etc/os-release
      printf 'DISTRO_ID=%q\nDISTRO_LIKE=%q\nDISTRO_NAME=%q\n' "${ID:-unknown}" "${ID_LIKE:-}" "${PRETTY_NAME:-${NAME:-Linux}}"
    )"
  fi
  local t
  for t in $DISTRO_ID $DISTRO_LIKE; do
    case "$t" in
      debian|ubuntu) FAMILY=debian ;;
      arch|archarm) FAMILY=arch ;;
      fedora|rhel|centos) FAMILY=fedora ;;
      suse|opensuse|opensuse-*|sles|sled) FAMILY=suse ;;
      void) FAMILY=void ;;
      gentoo) FAMILY=gentoo ;;
      alpine) FAMILY=alpine ;;
      nixos) FAMILY=nixos ;;
      *) continue ;;
    esac
    break
  done
  if [ "$FAMILY" = unknown ]; then  # fall back to the package manager present
    if have apt-get; then FAMILY=debian
    elif have pacman; then FAMILY=arch
    elif have dnf || have yum; then FAMILY=fedora
    elif have zypper; then FAMILY=suse
    elif have xbps-install; then FAMILY=void
    elif have emerge; then FAMILY=gentoo
    fi
  fi
  # Image-based systems (Silverblue/Kinoite/Bazzite/Aurora, SteamOS, MicroOS):
  # the OS package manager cannot install into /usr, so use /opt + /usr/local.
  if [ -e /run/ostree-booted ] || [ "$DISTRO_ID" = steamos ] \
     || { have findmnt && findmnt -n -o OPTIONS --target /usr 2>/dev/null | tr ',' '\n' | grep -qx ro; }; then
    IMMUTABLE=1
  fi
}

check_libc() {
  local v="" lib
  # getconf is not installed everywhere (e.g. minimal openSUSE), so fall back to
  # glibc's ldd banner, then to executing libc.so.6, which prints its version.
  v=$(getconf GNU_LIBC_VERSION 2>/dev/null | awk '{print $2}') || true
  if [ -z "$v" ] && have ldd; then
    v=$(ldd --version 2>&1 | head -n1 | grep -iE 'glibc|gnu libc' | grep -oE '[0-9]+\.[0-9]+' | tail -n1) || true
  fi
  if [ -z "$v" ]; then
    for lib in /lib64/libc.so.6 /lib/x86_64-linux-gnu/libc.so.6 /lib/aarch64-linux-gnu/libc.so.6 /usr/lib/libc.so.6 /lib/libc.so.6; do
      [ -x "$lib" ] || continue
      v=$("$lib" 2>/dev/null | head -n1 | grep -oE '[0-9]+\.[0-9]+' | head -n1) || true
      [ -n "$v" ] && break
    done
  fi
  if [ -z "$v" ]; then
    die "glibc not found (musl-based systems such as Alpine or Void-musl are not supported: Claude Desktop is a glibc binary).
       Workaround: distrobox create -i ubuntu:24.04 && distrobox enter, then rerun this installer inside it."
  fi
  version_ge "$v" 2.34 || die "glibc >= 2.34 is required (found $v). Upgrade your distro, or use distrobox with a newer image."
}

# ----------------------------------------------------------------------------
# verified access to Anthropic's signed package index
# ----------------------------------------------------------------------------
gpg_ready=0
gpg_setup() {
  [ "$gpg_ready" = 1 ] && return 0
  need gpg "install gnupg / gnupg2 / gpg2"
  GNUPGHOME="$WORK/gnupg"; export GNUPGHOME
  mkdir -m 700 "$GNUPGHOME"
  printf '%s\n' "$ANTHROPIC_KEY" | gpg --batch --quiet --import 2>/dev/null || die "could not import the embedded signing key"
  local fpr
  fpr=$(gpg --batch --with-colons --fingerprint 2>/dev/null | awk -F: '$1=="fpr"{print $10; exit}')
  [ "$fpr" = "$KEY_FPR" ] || die "embedded signing key fingerprint mismatch ($fpr): refusing to continue"
  gpg_ready=1
}

release_ready=0
load_release() {  # verify InRelease, keep only the signed content in $WORK/Release
  [ "$release_ready" = 1 ] && return 0
  gpg_setup
  say "Verifying Anthropic's signed package index"
  fetch "$APT_BASE/dists/stable/InRelease" "$WORK/InRelease"
  local status signer vu vu_s
  status=$(gpg --batch --status-fd 1 --output "$WORK/Release" --decrypt "$WORK/InRelease" 2>/dev/null) \
    || die "InRelease signature verification FAILED: refusing to install"
  # VALIDSIG <sig-fpr> ... <primary-fpr>: the last field is the primary key.
  signer=$(printf '%s\n' "$status" | awk '$2=="VALIDSIG"{print $NF; exit}')
  [ "$signer" = "$KEY_FPR" ] || die "index signed by an unexpected key (${signer:-none})"
  vu=$(sed -n 's/^Valid-Until: //p' "$WORK/Release")
  if [ -n "$vu" ] && vu_s=$(date -d "$vu" +%s 2>/dev/null); then
    [ "$vu_s" -ge "$(date +%s)" ] || die "signed index expired on $vu (stale mirror or replay): refusing"
  fi
  ok "signature by $KEY_FPR"
  release_ready=1
}

load_packages() {  # load_packages ARCH -> $WORK/entries-ARCH.tsv (version, file, sha256, size)
  local arch=$1 want out="$WORK/Packages-$1"
  [ -s "$WORK/entries-$arch.tsv" ] && return 0
  load_release
  want=$(awk -v f="main/binary-$arch/Packages" '/^SHA256:/{s=1;next} /^[^ ]/{s=0} s && $3==f {print $1; exit}' "$WORK/Release")
  case "$want" in *[!0-9a-f]*|'') die "no $arch Packages index in the signed release" ;; esac
  # by-hash is race-free against a concurrent repo update; fall back to the plain path
  fetch "$APT_BASE/dists/stable/main/binary-$arch/by-hash/SHA256/$want" "$out" 2>/dev/null \
    || fetch "$APT_BASE/dists/stable/main/binary-$arch/Packages" "$out"
  [ "$(sha256_of "$out")" = "$want" ] || die "Packages index hash mismatch for $arch: refusing"
  awk 'BEGIN{RS="";FS="\n"}
       { v=f=h=s=""
         for(i=1;i<=NF;i++){
           if($i ~ /^Version: /) v=substr($i,10)
           else if($i ~ /^Filename: /) f=substr($i,11)
           else if($i ~ /^SHA256: /) h=substr($i,9)
           else if($i ~ /^Size: /) s=substr($i,7)
         }
         if(v!="" && f!="" && h!="") print v "\t" f "\t" h "\t" s }' "$out" > "$WORK/entries-$arch.tsv"
  [ -s "$WORK/entries-$arch.tsv" ] || die "empty package index for $arch"
}

VERSION="" DEB_FILE="" DEB_SHA="" DEB_SIZE=0
select_release() {  # select_release ARCH [version|""] [sha256|""]
  local arch=$1 pin=${2:-} bysha=${3:-} line tab
  tab=$(printf '\t')
  load_packages "$arch"
  if [ -n "$bysha" ]; then
    line=$(awk -F'\t' -v h="$bysha" '$3==h' "$WORK/entries-$arch.tsv" | head -n1)
    [ -n "$line" ] || die "this .deb is not a release in Anthropic's signed index (sha256 $bysha): refusing"
  elif [ -n "$pin" ]; then
    line=$(awk -F'\t' -v v="$pin" '$1==v' "$WORK/entries-$arch.tsv" | head -n1)
    [ -n "$line" ] || die "version $pin is not in the index for $arch"
  else
    line=$(sort -t "$tab" -k1,1V "$WORK/entries-$arch.tsv" | tail -n1)
  fi
  VERSION=$(printf '%s' "$line" | cut -f1)
  DEB_FILE=$(printf '%s' "$line" | cut -f2)
  DEB_SHA=$(printf '%s' "$line" | cut -f3)
  DEB_SIZE=$(printf '%s' "$line" | cut -f4)
  case "$DEB_FILE" in pool/*.deb) ;; *) die "unexpected file path in index: $DEB_FILE" ;; esac
  case "$DEB_FILE" in *..*|*[!A-Za-z0-9._/+~-]*) die "unsafe file path in index: $DEB_FILE" ;; esac
  case "$VERSION" in *[!0-9A-Za-z.+~-]*) die "unsafe version string in index" ;; esac
  [ ${#DEB_SHA} -eq 64 ] || die "malformed sha256 in index"
}

DEB=""
obtain_deb() {  # sets VERSION/DEB and leaves a verified .deb at $DEB
  if [ -n "$LOCAL_DEB" ]; then
    [ -r "$LOCAL_DEB" ] || die "cannot read $LOCAL_DEB"
    say "Checking $LOCAL_DEB against the signed index"
    select_release "$DEB_ARCH" "" "$(sha256_of "$LOCAL_DEB")"
    DEB="$WORK/claude-desktop_${VERSION}_${DEB_ARCH}.deb"
    cp "$LOCAL_DEB" "$DEB"
    ok "matches official release $VERSION"
    return 0
  fi
  select_release "$DEB_ARCH" "$PIN_VERSION"
  local cache="${XDG_CACHE_HOME:-$HOME/.cache}/$TOOL"
  DEB="$WORK/claude-desktop_${VERSION}_${DEB_ARCH}.deb"
  if [ -f "$cache/${DEB##*/}" ] && [ "$(sha256_of "$cache/${DEB##*/}")" = "$DEB_SHA" ]; then
    cp "$cache/${DEB##*/}" "$DEB"; ok "using cached download"
  else
    say "Downloading Claude Desktop $VERSION ($DEB_ARCH, $(( ${DEB_SIZE:-0} / 1048576 )) MiB)"
    fetch "$APT_BASE/$DEB_FILE" "$DEB" progress
  fi
  [ "$(sha256_of "$DEB")" = "$DEB_SHA" ] || die "SHA-256 mismatch for the downloaded .deb: refusing"
  ok "sha256 $DEB_SHA"
  if mkdir -p "$cache" 2>/dev/null; then
    rm -f "$cache"/claude-desktop_*.deb 2>/dev/null || true
    cp "$DEB" "$cache/" 2>/dev/null || true
  fi
}

# A .deb is an `ar` archive. Parse it in plain shell so binutils is not needed.
DATA_TAR=""
deb_data_tar() {
  local f=$1 off=8 total hdr name size
  [ "$(head -c 7 "$f")" = '!<arch>' ] || die "$f is not a .deb (ar) archive"
  total=$(wc -c < "$f" | tr -d ' ')
  while [ $((off + 60)) -le "$total" ]; do
    hdr=$(dd if="$f" bs=1 skip="$off" count=60 2>/dev/null)
    name=$(printf '%s' "${hdr:0:16}" | tr -d ' '); name=${name%/}
    size=$(printf '%s' "${hdr:48:10}" | tr -d ' ')
    case "$size" in ''|*[!0-9]*) die "corrupt .deb member header" ;; esac
    case "$name" in
      data.tar|data.tar.xz|data.tar.gz|data.tar.zst|data.tar.bz2)
        DATA_TAR="$WORK/$name"
        tail -c +"$((off + 61))" "$f" | head -c "$size" > "$DATA_TAR"
        break ;;
    esac
    off=$((off + 60 + size + size % 2))
  done
  [ -n "$DATA_TAR" ] || die "no data.tar member in $f"
  case "$DATA_TAR" in *.xz) need xz ;; *.zst) need zstd ;; *.bz2) need bzip2 ;; esac
}

# ----------------------------------------------------------------------------
# distro dependencies (derived from the binary's ELF DT_NEEDED list + the .deb
# control file). libasound.so.2 is a hard NEEDED library even though the .deb
# only "Recommends" it.
# ----------------------------------------------------------------------------
CORE_PKGS="" VM_PKGS="" EXTRA_PKGS="" TOOL_PKGS=""
deps_for_family() {
  case "$FAMILY" in
    arch)
      TOOL_PKGS="gnupg xz gawk tar"
      CORE_PKGS="gtk3 nss alsa-lib libnotify libsecret libxtst libdrm mesa libxcb at-spi2-core libcups util-linux-libs xdg-utils xdg-desktop-portal"
      EXTRA_PKGS="bubblewrap socat"
      if [ "$DEB_ARCH" = amd64 ]; then VM_PKGS="qemu-system-x86 edk2-ovmf virtiofsd"; else VM_PKGS="qemu-system-aarch64 edk2-aarch64 virtiofsd"; fi ;;
    fedora)
      TOOL_PKGS="gnupg2 xz gawk tar"
      CORE_PKGS="gtk3 nss alsa-lib libnotify libsecret libXtst libdrm mesa-libgbm libxcb at-spi2-core cups-libs libuuid xdg-utils xdg-desktop-portal"
      EXTRA_PKGS="bubblewrap socat"
      if [ "$DEB_ARCH" = amd64 ]; then VM_PKGS="qemu-system-x86-core edk2-ovmf virtiofsd"; else VM_PKGS="qemu-system-aarch64-core edk2-aarch64 virtiofsd"; fi ;;
    suse)
      TOOL_PKGS="gpg2 xz gawk tar"
      CORE_PKGS="libgtk-3-0 mozilla-nss libasound2 libnotify4 libsecret-1-0 libXtst6 libdrm2 libgbm1 libxcb1 libatspi0 libcups2 libuuid1 xdg-utils xdg-desktop-portal"
      EXTRA_PKGS="bubblewrap socat"
      if [ "$DEB_ARCH" = amd64 ]; then VM_PKGS="qemu-x86 qemu-ovmf-x86_64 virtiofsd"; else VM_PKGS="qemu-arm qemu-uefi-aarch64 virtiofsd"; fi ;;
    void)
      TOOL_PKGS="gnupg xz gawk tar"
      CORE_PKGS="gtk+3 nss alsa-lib libnotify libsecret libXtst libdrm libgbm libxcb at-spi2-core libcups libuuid xdg-utils xdg-desktop-portal"
      EXTRA_PKGS="bubblewrap socat"
      VM_PKGS="qemu edk2-ovmf virtiofsd" ;;
    debian)
      TOOL_PKGS="gpg xz-utils tar"
      EXTRA_PKGS="bubblewrap socat"
      if [ "$DEB_ARCH" = amd64 ]; then VM_PKGS="qemu-system-x86 ovmf virtiofsd"; else VM_PKGS="qemu-system-arm qemu-efi-aarch64 virtiofsd"; fi ;;
  esac
}

pkg_install() {  # tolerant: try all at once, then one by one, and report failures
  [ $# -gt 0 ] || return 0
  local p failed=""
  _pm() {
    case "$FAMILY" in
      arch)   as_root pacman -S --needed --noconfirm "$@" ;;
      fedora) if have dnf; then as_root dnf install -y "$@"; else as_root yum install -y "$@"; fi ;;
      suse)   as_root zypper --non-interactive install --no-recommends "$@" ;;
      void)   as_root xbps-install -y "$@" ;;
      debian) as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "$@" ;;
      *) return 1 ;;
    esac
  }
  _pm "$@" >&2 && return 0
  warn "batch install failed; retrying packages individually"
  for p in "$@"; do _pm "$p" >&2 || failed="$failed $p"; done
  [ -z "$failed" ] || warn "could not install:$failed (the library check below shows whether that matters)"
}

install_deps() {
  [ "$DEPS" = 1 ] || { info "skipping dependency installation (--no-deps)"; return 0; }
  if [ "$IMMUTABLE" = 1 ]; then
    warn "image-based OS detected: not installing OS packages. Desktop images normally ship the needed libraries; the library check will tell you if one is missing."
    return 0
  fi
  case "$FAMILY" in
    arch|fedora|suse|void) ;;
    *) warn "no dependency map for '$DISTRO_ID': install GTK3, NSS, ALSA, libsecret, libnotify, libgbm, at-spi and xdg-desktop-portal with your package manager"; return 0 ;;
  esac
  say "Installing dependencies ($FAMILY)"
  # shellcheck disable=SC2086
  pkg_install $CORE_PKGS $EXTRA_PKGS
  if [ "$COWORK" = 1 ]; then
    say "Installing Cowork VM dependencies"
    # shellcheck disable=SC2086
    pkg_install $VM_PKGS
  fi
}

ensure_tools() {
  local missing="" p
  have gpg || missing="$missing gpg"
  have xz || missing="$missing xz"
  have awk || missing="$missing awk"
  have tar || missing="$missing tar"
  [ -z "$missing" ] && return 0
  if [ "$DEPS" = 1 ] && [ "$IMMUTABLE" = 0 ] && [ -n "$TOOL_PKGS" ] && [ "$USER_MODE" = 0 ]; then
    say "Installing installer prerequisites:$missing"
    # shellcheck disable=SC2086
    pkg_install $TOOL_PKGS
  fi
  for p in gpg xz awk tar; do need "$p"; done
}

check_libs() {  # check_libs /path/to/claude-desktop
  local bin=$1 missing
  have ldd || return 0
  missing=$(LD_LIBRARY_PATH="${bin%/*}" ldd "$bin" 2>/dev/null | awk '/not found/{print $1}' | sort -u | tr '\n' ' ')
  if [ -n "$missing" ]; then
    warn "missing shared libraries: $missing"
    info "Install the packages that provide them, then start Claude again."
    return 1
  fi
  ok "all shared libraries resolve"
}

check_sandbox() {  # Chromium needs user namespaces OR a setuid chrome-sandbox
  local sandbox=$1 userns=1
  [ "$(cat /proc/sys/kernel/unprivileged_userns_clone 2>/dev/null || echo 1)" = 0 ] && userns=0
  [ "$(cat /proc/sys/user/max_user_namespaces 2>/dev/null || echo 1)" = 0 ] && userns=0
  if [ "$userns" = 0 ] && [ ! -u "$sandbox" ]; then
    warn "unprivileged user namespaces are disabled and chrome-sandbox is not setuid: Claude will not start."
    info "Fix: install system-wide (without --user), or enable user namespaces (sysctl kernel.unprivileged_userns_clone=1)."
  fi
}

# ----------------------------------------------------------------------------
# Cowork VM compatibility. Static analysis of app.asar shows Cowork's QEMU
# launcher only probes Debian firmware paths:
#   x86_64: /usr/share/OVMF/OVMF_CODE_4M.fd, /usr/share/OVMF/OVMF_CODE.fd
#   arm64 : /usr/share/AAVMF/AAVMF_CODE.fd
# and runs /usr/bin/qemu-system-{x86_64,aarch64}. Other distros install the
# same firmware elsewhere, so link it into the expected place.
# ----------------------------------------------------------------------------
COWORK_LINKS=""
fix_cowork() {
  [ "$OS" = Linux ] || return 0
  if [ "$USER_MODE" = 1 ]; then
    info "Cowork firmware links need root; skipped in --user mode (run '$TOOL fix-cowork' with sudo rights later)"
    return 0
  fi
  local c size target linked=0
  if [ "$DEB_ARCH" = amd64 ]; then
    if [ -e /usr/share/OVMF/OVMF_CODE_4M.fd ] || [ -e /usr/share/OVMF/OVMF_CODE.fd ]; then
      ok "Cowork UEFI firmware present"; linked=1
    else
      for c in /usr/share/edk2/x64/OVMF_CODE.4m.fd /usr/share/edk2/ovmf/OVMF_CODE.fd \
               /usr/share/qemu/ovmf-x86_64-4m-code.bin /usr/share/edk2-ovmf/x64/OVMF_CODE.fd \
               /usr/share/edk2/x64/OVMF_CODE.fd /usr/share/qemu/ovmf-x86_64-code.bin \
               /usr/share/edk2-ovmf/OVMF_CODE.fd; do
        [ -f "$c" ] || continue
        size=$(wc -c < "$c" | tr -d ' ')
        # 4 MiB flash layout = ~3.5 MiB CODE volume; the 2 MiB layout is ~1.9 MiB
        if [ "$size" -ge 3145728 ]; then target=/usr/share/OVMF/OVMF_CODE_4M.fd; else target=/usr/share/OVMF/OVMF_CODE.fd; fi
        if [ -e "$target" ] || [ -L "$target" ]; then continue; fi
        as_root mkdir -p /usr/share/OVMF
        as_root ln -s "$c" "$target"
        COWORK_LINKS="$COWORK_LINKS $target"
        ok "linked $target -> $c"; linked=1
      done
    fi
    [ -x /usr/bin/qemu-system-x86_64 ] || info "Cowork's local VM also needs /usr/bin/qemu-system-x86_64 (use --with-cowork)"
  else
    if [ -e /usr/share/AAVMF/AAVMF_CODE.fd ]; then
      ok "Cowork UEFI firmware present"; linked=1
    else
      for c in /usr/share/edk2/aarch64/QEMU_EFI-pflash.raw /usr/share/qemu/aavmf-aarch64-code.bin; do
        [ -f "$c" ] || continue
        as_root mkdir -p /usr/share/AAVMF
        as_root ln -s "$c" /usr/share/AAVMF/AAVMF_CODE.fd
        COWORK_LINKS="$COWORK_LINKS /usr/share/AAVMF/AAVMF_CODE.fd"
        ok "linked /usr/share/AAVMF/AAVMF_CODE.fd -> $c"; linked=1; break
      done
    fi
    [ -x /usr/bin/qemu-system-aarch64 ] || info "Cowork's local VM also needs /usr/bin/qemu-system-aarch64 (use --with-cowork)"
  fi
  [ "$linked" = 1 ] || info "Cowork's local VM needs UEFI firmware: rerun with --with-cowork (optional; chat and Claude Code work without it)"
  if [ -n "$COWORK_LINKS" ]; then
    as_root mkdir -p /var/lib/$TOOL
    # shellcheck disable=SC2086
    printf '%s\n' $COWORK_LINKS | as_root tee -a /var/lib/$TOOL/cowork-links >/dev/null
  fi
}

# ----------------------------------------------------------------------------
# install state (never sourced: parsed as KEY=VALUE)
# ----------------------------------------------------------------------------
system_state_dir=/var/lib/$TOOL
user_state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/$TOOL"
state_dir() { if [ "$USER_MODE" = 1 ]; then echo "$user_state_dir"; else echo "$system_state_dir"; fi; }

write_state() {  # write_state METHOD VERSION
  local d; d=$(state_dir)
  P mkdir -p "$d"
  printf 'METHOD=%s\nVERSION=%s\nUSER_MODE=%s\nINSTALLER=%s\n' "$1" "$2" "$USER_MODE" "$TOOL_VERSION" \
    | P tee "$d/state" >/dev/null
}

ST_METHOD="" ST_VERSION=""
read_state() {
  local f k v
  if [ -f "$user_state_dir/state" ] && [ ! -f "$system_state_dir/state" ]; then USER_MODE=1; fi
  f="$(state_dir)/state"
  [ -f "$f" ] || return 1
  while IFS='=' read -r k v; do
    case "$k" in METHOD) ST_METHOD=$v ;; VERSION) ST_VERSION=$v ;; esac
  done < "$f"
  [ -n "$ST_METHOD" ]
}

install_helper() {  # put a copy of this installer on PATH for update/uninstall/status
  local bindir src
  if [ "$USER_MODE" = 1 ]; then bindir="$HOME/.local/bin"; else bindir=/usr/local/bin; fi
  src="${BASH_SOURCE[0]:-}"
  if [ -z "$src" ] || [ ! -f "$src" ] || ! grep -q "^readonly TOOL=$TOOL\$" "$src" 2>/dev/null; then
    src="$WORK/self.sh"
    fetch "$RAW_URL" "$src" 2>/dev/null || { warn "could not install the '$TOOL' helper command"; return 0; }
    grep -q "^readonly TOOL=$TOOL\$" "$src" || { warn "downloaded helper looks wrong; skipped"; return 0; }
  fi
  P mkdir -p "$bindir"
  P install -m 0755 "$src" "$bindir/$TOOL"
}

# ----------------------------------------------------------------------------
# Linux install methods
# ----------------------------------------------------------------------------
# First package that apt can actually install. `apt-cache show` is not enough: a name
# that is merely *referenced* (e.g. libasound2t64 in Claude's own Recommends on
# Debian 12) is "known" without having an installation candidate.
apt_pick() {
  local p cand
  for p in "$@"; do
    cand=$(apt-cache policy "$p" 2>/dev/null | awk '/Candidate:/{print $2; exit}')
    case "$cand" in ''|'(none)') continue ;; esac
    echo "$p"; return 0
  done
  return 0
}

install_apt() {
  # Register Anthropic's own repository exactly as its .deb postinst would, using the
  # same file names and marker line, so the package's maintainer scripts adopt it.
  say "Adding Anthropic's official apt repository"
  printf '%s\n' "$ANTHROPIC_KEY" | as_root tee /usr/share/keyrings/claude-desktop-archive-keyring.asc >/dev/null
  as_root chmod 0644 /usr/share/keyrings/claude-desktop-archive-keyring.asc
  if [ ! -e /etc/apt/sources.list.d/claude-desktop.list ] \
     || [ "$(head -n1 /etc/apt/sources.list.d/claude-desktop.list)" = "### Managed by the claude-desktop package." ]; then
    printf '%s\n' "### Managed by the claude-desktop package." \
      "### Set CLAUDE_DESKTOP_ADD_REPO=\"true\"|\"false\" in /etc/default/claude-desktop" \
      "### to force this entry on or off; remove this file too when opting out." \
      "deb [arch=amd64,arm64 signed-by=/usr/share/keyrings/claude-desktop-archive-keyring.asc] $APT_BASE stable main" \
      | as_root tee /etc/apt/sources.list.d/claude-desktop.list >/dev/null
  fi
  as_root env DEBIAN_FRONTEND=noninteractive apt-get update >&2
  local spec=claude-desktop extras=""
  [ -n "$PIN_VERSION" ] && spec="claude-desktop=$PIN_VERSION"
  if [ "$DEPS" = 0 ]; then
    as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "$spec" >&2
  elif [ "$COWORK" = 1 ]; then
    as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y "$spec" >&2   # Recommends = Cowork VM stack
  else
    # Skip the heavy QEMU Recommends, but keep what the app really needs.
    extras="$(apt_pick libasound2t64 libasound2) $(apt_pick libayatana-appindicator3-1 libappindicator3-1) $(apt_pick gnome-keyring) bubblewrap socat"
    # shellcheck disable=SC2086
    as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "$spec" $extras >&2
  fi
  VERSION=$(dpkg-query -W -f='${Version}' claude-desktop 2>/dev/null || echo "$PIN_VERSION")
  write_state apt "$VERSION"
  check_libs /usr/lib/claude-desktop/claude-desktop || true
}

install_pacman_repo() {
  local repo
  repo=$(pacman -Si claude-desktop 2>/dev/null | awk -F': ' '/^Repository/{print $2; exit}')
  say "Installing claude-desktop from your configured pacman repository [$repo]"
  as_root pacman -S --needed --noconfirm claude-desktop >&2
  VERSION=$(pacman -Q claude-desktop | awk '{print $2}')
  write_state pacman-repo "$VERSION"
  fix_cowork
  check_libs /usr/lib/claude-desktop/claude-desktop || true
}

write_pkgbuild() {  # write_pkgbuild DIR  (needs select_release done for both arches)
  local dir=$1 ver=$2 f64=$3 s64=$4 fa64=$5 sa64=$6
  mkdir -p "$dir"
  {
    cat <<EOF
# Generated by $TOOL $TOOL_VERSION ($REPO_URL)
# Repackages Anthropic's OFFICIAL Linux build. Sources come straight from
# downloads.claude.ai and are pinned to the SHA-256 published in Anthropic's
# OpenPGP-signed apt index (key $KEY_FPR).
pkgname=claude-desktop
pkgver=$ver
pkgrel=1
pkgdesc="Claude Desktop: Anthropic's official desktop app (Chat, Cowork, Claude Code)"
arch=('x86_64'$( [ -n "$fa64" ] && printf " 'aarch64'"))
url="https://claude.ai/download"
license=('LicenseRef-Anthropic-Proprietary')
depends=(gtk3 nss alsa-lib libnotify libsecret libxtst libdrm mesa libxcb at-spi2-core
         libcups util-linux-libs xdg-utils xdg-desktop-portal)
optdepends=('gnome-keyring: store credentials in the Secret Service keyring'
            'bubblewrap: Claude Code sandboxing'
            'socat: Claude Code sandboxing'
            'qemu-system-x86: Cowork local VM (x86_64)'
            'edk2-ovmf: UEFI firmware for the Cowork VM (x86_64)'
            'qemu-system-aarch64: Cowork local VM (aarch64)'
            'edk2-aarch64: UEFI firmware for the Cowork VM (aarch64)'
            'virtiofsd: system virtiofsd (a bundled copy is used otherwise)')
conflicts=('claude-desktop-bin')
options=('!strip' '!debug')
source_x86_64=("claude-desktop_\${pkgver}_amd64.deb::$APT_BASE/$f64")
sha256sums_x86_64=('$s64')
EOF
    if [ -n "$fa64" ]; then
      # shellcheck disable=SC2016
      printf 'source_aarch64=("claude-desktop_${pkgver}_arm64.deb::%s/%s")\n' "$APT_BASE" "$fa64"
      printf "sha256sums_aarch64=('%s')\n" "$sa64"
    fi
    cat <<'EOF'

package() {
  bsdtar -xf "$srcdir"/data.tar.* -C "$pkgdir" ./usr
  cd "$pkgdir"
  rm -rf usr/share/lintian
  # Chromium sandbox helper, used when unprivileged user namespaces are off
  chmod 4755 usr/lib/claude-desktop/chrome-sandbox
  # What the Debian postinst does at configure time, done declaratively here
  # (pacman's own hooks then refresh the MIME/desktop databases).
  install -Dm644 usr/lib/claude-desktop/resources/linux-mime/com.anthropic.Claude.xml \
    usr/share/mime/packages/com.anthropic.Claude.xml
  if [ -d usr/lib/claude-desktop/resources/gnome-search-provider ]; then
    install -Dm644 usr/lib/claude-desktop/resources/gnome-search-provider/com.anthropic.Claude.search-provider.ini \
      usr/share/gnome-shell/search-providers/com.anthropic.Claude.search-provider.ini
    install -Dm644 usr/lib/claude-desktop/resources/gnome-search-provider/com.anthropic.Claude.SearchProvider.service \
      usr/share/dbus-1/services/com.anthropic.Claude.SearchProvider.service
  fi
  if [ -x usr/lib/claude-desktop/resources/bin/ccd ]; then
    ln -s ../lib/claude-desktop/resources/bin/ccd usr/bin/ccd
  fi
  # Cowork's VM launcher only probes Debian's firmware path. Point it at Arch's
  # edk2-ovmf file; the link simply dangles until edk2-ovmf is installed.
  if [ "$CARCH" = x86_64 ]; then
    install -d usr/share/OVMF
    ln -s ../edk2/x64/OVMF_CODE.4m.fd usr/share/OVMF/OVMF_CODE_4M.fd
  fi
  install -Dm644 usr/share/doc/claude-desktop/copyright "usr/share/licenses/$pkgname/copyright"
}
EOF
  } > "$dir/PKGBUILD"
}

emit_pkgbuild() {  # emit_pkgbuild DIR [version]
  local dir=$1 ver f64 s64 fa64="" sa64=""
  select_release amd64 "${2:-}"; ver=$VERSION f64=$DEB_FILE s64=$DEB_SHA
  if (load_packages arm64) 2>/dev/null && awk -F'\t' -v v="$ver" '$1==v{f=1} END{exit !f}' "$WORK/entries-arm64.tsv"; then
    select_release arm64 "$ver"; fa64=$DEB_FILE sa64=$DEB_SHA
  fi
  write_pkgbuild "$dir" "$ver" "$f64" "$s64" "$fa64" "$sa64"
  VERSION=$ver
  ok "wrote $dir/PKGBUILD for claude-desktop $ver"
}

install_pacman_build() {
  need makepkg; need bsdtar "install libarchive"
  [ "$DEPS" = 1 ] && ! have fakeroot && pkg_install fakeroot
  need fakeroot "install fakeroot (base-devel)"
  obtain_deb
  local bdir="$WORK/pkg" ver=$VERSION pkg f
  emit_pkgbuild "$bdir" "$ver"
  cp "$DEB" "$bdir/"   # same name as the PKGBUILD source: makepkg re-verifies and reuses it
  say "Building a native pacman package"
  local out="$WORK/out"
  mkdir -m 700 "$out"
  if [ "$(id -u)" -eq 0 ]; then
    # makepkg refuses to run as root. Build as a transient single-use account that
    # nothing else runs as (never the shared 'nobody'), kill anything it leaves
    # behind, and install only from a root-owned 0700 copy, so no other principal
    # can swap the package between the build and `pacman -U`.
    need useradd; need runuser
    BUILD_USER="cda-build-$$"
    useradd --system --no-create-home --home-dir "$bdir" --shell /usr/bin/nologin "$BUILD_USER" \
      || die "could not create a temporary build user"
    chmod 711 "$WORK"
    chown -R "$BUILD_USER" "$bdir"
    (cd "$bdir" && runuser -u "$BUILD_USER" -- env HOME="$bdir" PKGDEST="$bdir" SRCDEST="$bdir" BUILDDIR="$bdir/build" \
      makepkg -f --nodeps --noconfirm >&2)
    pkill -KILL -u "$BUILD_USER" 2>/dev/null || true
  else
    (cd "$bdir" && PKGDEST="$bdir" SRCDEST="$bdir" BUILDDIR="$bdir/build" makepkg -f --nodeps --noconfirm >&2)
  fi
  pkg=""
  for f in "$bdir"/claude-desktop-"$ver"-*.pkg.tar*; do
    case "$f" in *.sig) ;; *) if [ -f "$f" ] && [ ! -L "$f" ]; then pkg=$f; fi ;; esac
  done
  [ -n "$pkg" ] || die "makepkg did not produce a package"
  cp "$pkg" "$out/"
  pkg="$out/${pkg##*/}"
  remove_build_user
  as_root pacman -U --noconfirm "$pkg" >&2
  write_state pacman-build "$ver"
  check_libs /usr/lib/claude-desktop/claude-desktop || true
}

generic_paths() {
  if [ "$USER_MODE" = 1 ]; then
    APPDIR="$HOME/.local/opt/claude-desktop" BINDIR="$HOME/.local/bin" SHAREDIR="${XDG_DATA_HOME:-$HOME/.local/share}"
  else
    APPDIR=/opt/claude-desktop BINDIR=/usr/local/bin SHAREDIR=/usr/local/share
  fi
}

install_generic() {
  generic_paths
  obtain_deb
  deb_data_tar "$DEB"
  local stage="$APPDIR.staging" exec_path icon size manifest="" app
  say "Installing Claude Desktop $VERSION to $APPDIR"
  P rm -rf "$stage"; P mkdir -p "$stage"
  P tar -xf "$DATA_TAR" -C "$stage" --no-same-owner ./usr
  app="$stage/usr/lib/claude-desktop"
  [ -x "$app/claude-desktop" ] || die "unexpected package layout (no usr/lib/claude-desktop/claude-desktop)"
  if [ "$USER_MODE" = 1 ]; then
    chmod 0755 "$app/chrome-sandbox"
  else
    as_root chown root:root "$app/chrome-sandbox"; as_root chmod 4755 "$app/chrome-sandbox"
  fi
  P rm -rf "$APPDIR.old"
  [ -d "$APPDIR" ] && P mv "$APPDIR" "$APPDIR.old"
  P mkdir -p "${APPDIR%/*}"
  P mv "$app" "$APPDIR"
  P rm -rf "$APPDIR.old"
  manifest="$APPDIR"

  P mkdir -p "$BINDIR" "$SHAREDIR/applications" "$SHAREDIR/mime/packages"
  P ln -sfn "$APPDIR/claude-desktop" "$BINDIR/claude-desktop"; manifest="$manifest
$BINDIR/claude-desktop"
  if [ -x "$APPDIR/resources/bin/ccd" ] && { [ ! -e "$BINDIR/ccd" ] || [ -L "$BINDIR/ccd" ]; }; then
    P ln -sfn "$APPDIR/resources/bin/ccd" "$BINDIR/ccd"; manifest="$manifest
$BINDIR/ccd"
  fi
  exec_path="$APPDIR/claude-desktop"
  case "$exec_path" in *' '*) exec_path="\"$exec_path\"" ;; esac
  sed "s|^Exec=claude-desktop|Exec=$exec_path|" "$stage/usr/share/applications/com.anthropic.Claude.desktop" > "$WORK/claude.desktop"
  P install -m 0644 "$WORK/claude.desktop" "$SHAREDIR/applications/com.anthropic.Claude.desktop"
  manifest="$manifest
$SHAREDIR/applications/com.anthropic.Claude.desktop"
  for icon in "$stage"/usr/share/icons/hicolor/*/apps/claude-desktop.png; do
    [ -f "$icon" ] || continue
    size=${icon%/apps/*}; size=${size##*/}
    P install -D -m 0644 "$icon" "$SHAREDIR/icons/hicolor/$size/apps/claude-desktop.png"
    manifest="$manifest
$SHAREDIR/icons/hicolor/$size/apps/claude-desktop.png"
  done
  if [ -f "$APPDIR/resources/linux-mime/com.anthropic.Claude.xml" ]; then
    P install -m 0644 "$APPDIR/resources/linux-mime/com.anthropic.Claude.xml" "$SHAREDIR/mime/packages/com.anthropic.Claude.xml"
    manifest="$manifest
$SHAREDIR/mime/packages/com.anthropic.Claude.xml"
  fi
  P rm -rf "$stage"
  have update-mime-database && P update-mime-database "$SHAREDIR/mime" >/dev/null 2>&1 || true
  have update-desktop-database && P update-desktop-database -q "$SHAREDIR/applications" 2>/dev/null || true
  # register the claude:// handler for the installing user (needed for sign-in)
  if have xdg-mime && [ "$(id -u)" -ne 0 ]; then
    xdg-mime default com.anthropic.Claude.desktop x-scheme-handler/claude 2>/dev/null || true
  fi

  P mkdir -p "$(state_dir)"
  printf '%s\n' "$manifest" | P tee "$(state_dir)/manifest" >/dev/null
  write_state generic "$VERSION"
  check_sandbox "$APPDIR/chrome-sandbox"
  fix_cowork
  check_libs "$APPDIR/claude-desktop" || true
  if [ "$USER_MODE" = 1 ]; then
    case ":$PATH:" in *":$BINDIR:"*) ;; *) warn "$BINDIR is not on your PATH; launch Claude from your app menu or add it to PATH" ;; esac
  fi
}

choose_linux_method() {
  if [ "$USER_MODE" = 1 ]; then METHOD=generic; return 0; fi
  case "$METHOD" in
    apt|pacman-repo|pacman-build|generic) return 0 ;;
    auto) ;;
    *) die "unknown --method for Linux: $METHOD" ;;
  esac
  if [ "$IMMUTABLE" = 1 ]; then
    if [ -n "$LOCAL_DEB" ] || [ -n "$PIN_VERSION" ] || [ -w /opt ] || [ -e /run/ostree-booted ]; then METHOD=generic
    else METHOD=generic USER_MODE=1; warn "read-only system: installing for the current user (--user)"; fi
    return 0
  fi
  case "$FAMILY" in
    debian) if have apt-get && [ -z "$LOCAL_DEB" ]; then METHOD=apt; else METHOD=generic; fi ;;
    arch)
      if [ -z "$LOCAL_DEB" ] && [ -z "$PIN_VERSION" ] && pacman -Si claude-desktop >/dev/null 2>&1; then METHOD=pacman-repo
      elif have makepkg; then METHOD=pacman-build
      else METHOD=generic; fi ;;
    nixos) die "NixOS has no FHS /usr/lib layout for prebuilt Electron apps. Use distrobox (distrobox create -i ubuntu:24.04) and run this installer inside it." ;;
    *) METHOD=generic ;;
  esac
}

linux_install() {
  detect_linux
  check_libc
  deps_for_family
  choose_linux_method
  say "Claude Desktop installer: $DISTRO_NAME ($FAMILY, $DEB_ARCH) -> method: $METHOD$( [ "$USER_MODE" = 1 ] && echo ' (user)')"
  if [ "$DRY_RUN" = 1 ]; then
    info "family=$FAMILY id=$DISTRO_ID like='$DISTRO_LIKE' immutable=$IMMUTABLE user=$USER_MODE deps=$DEPS cowork=$COWORK"
    info "core deps: ${CORE_PKGS:-n/a}"
    info "cowork deps: ${VM_PKGS:-n/a}"
    exit 0
  fi
  case "$METHOD" in pacman-build|generic) ensure_tools ;; esac
  case "$METHOD" in
    apt) install_apt ;;
    pacman-repo) install_deps_vm_only; install_pacman_repo ;;
    pacman-build) install_deps; install_pacman_build; fix_cowork ;;
    generic) install_deps; install_generic ;;
  esac
  install_helper
  echo >&2
  ok "Claude Desktop ${VERSION:-} installed. Launch \"Claude\" from your app menu, or run: claude-desktop"
  info "Update: $TOOL update    Remove: $TOOL uninstall    Status: $TOOL status"
}

install_deps_vm_only() {  # pacman-repo pulls its own deps; only add Cowork extras
  if [ "$COWORK" = 1 ] && [ "$DEPS" = 1 ]; then
    # shellcheck disable=SC2086
    pkg_install $EXTRA_PKGS $VM_PKGS
  fi
}

remove_cowork_links() {
  local f=$system_state_dir/cowork-links l
  [ -f "$f" ] || return 0
  while read -r l; do
    [ -n "$l" ] && [ -L "$l" ] && as_root rm -f "$l"
  done < "$f"
  as_root rm -f "$f"
}

linux_uninstall() {
  detect_linux
  read_state || {
    if have dpkg-query && dpkg-query -W claude-desktop >/dev/null 2>&1; then ST_METHOD=apt
    elif have pacman && pacman -Q claude-desktop >/dev/null 2>&1; then ST_METHOD=pacman-build
    else die "no Claude Desktop installation by $TOOL found"; fi
  }
  say "Removing Claude Desktop (method: $ST_METHOD)"
  case "$ST_METHOD" in
    apt) as_root env DEBIAN_FRONTEND=noninteractive apt-get remove -y claude-desktop >&2 ;;
    pacman-repo|pacman-build) as_root pacman -R --noconfirm claude-desktop >&2 ;;
    generic)
      local p
      while read -r p; do
        case "$p" in
          ''|/|/usr|/usr/*bin|/opt|"$HOME") continue ;;
          */claude-desktop|*/ccd|*com.anthropic.Claude*|*/apps/claude-desktop.png) P rm -rf "$p" ;;
        esac
      done < "$(state_dir)/manifest"
      generic_paths
      have update-desktop-database && P update-desktop-database -q "$SHAREDIR/applications" 2>/dev/null || true
      have update-mime-database && P update-mime-database "$SHAREDIR/mime" >/dev/null 2>&1 || true ;;
  esac
  [ "$USER_MODE" = 1 ] || remove_cowork_links
  local bindir=/usr/local/bin; [ "$USER_MODE" = 1 ] && bindir="$HOME/.local/bin"
  P rm -rf "$(state_dir)"
  P rm -f "$bindir/$TOOL"
  ok "removed. Your settings and chats cache remain in ~/.config/Claude (delete it to reset)."
}

linux_status() {
  detect_linux
  printf 'system    : %s (%s, %s)\n' "$DISTRO_NAME" "$FAMILY" "$DEB_ARCH"
  if read_state; then
    printf 'installed : %s (method %s%s)\n' "$ST_VERSION" "$ST_METHOD" "$( [ "$USER_MODE" = 1 ] && echo ', user')"
  elif have dpkg-query && dpkg-query -W claude-desktop >/dev/null 2>&1; then
    printf 'installed : %s (dpkg, not managed by %s)\n' "$(dpkg-query -W -f='${Version}' claude-desktop)" "$TOOL"
  elif have pacman && pacman -Q claude-desktop >/dev/null 2>&1; then
    printf 'installed : %s (pacman, not managed by %s)\n' "$(pacman -Q claude-desktop | awk '{print $2}')" "$TOOL"
  else
    printf 'installed : no\n'
  fi
  if have gpg; then
    select_release "$DEB_ARCH" "" 2>/dev/null && printf 'latest    : %s (verified)\n' "$VERSION"
  fi
}

# installed claude-desktop version without epoch or pkgrel ("1:6.2-3" -> "6.2")
pacman_ver() { pacman -Q claude-desktop | awk '{v=$2; sub(/^[0-9]+:/, "", v); sub(/-[^-]*$/, "", v); print v}'; }

linux_update() {
  detect_linux
  read_state || die "nothing to update: Claude Desktop was not installed by $TOOL (run: $TOOL install)"
  deps_for_family
  case "$ST_METHOD" in
    apt)
      as_root env DEBIAN_FRONTEND=noninteractive apt-get update >&2
      as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y --only-upgrade claude-desktop >&2
      write_state apt "$(dpkg-query -W -f='${Version}' claude-desktop)" ;;
    pacman-repo)
      # Only touch the system when Anthropic has actually shipped something newer:
      # Arch can't upgrade one package alone, so an update here is a full -Syu.
      local cur
      cur=$(pacman_ver)
      ensure_tools
      select_release "$DEB_ARCH" ""
      if [ "$(vercmp "$cur" "$VERSION")" -ge 0 ]; then
        local now; now=$(pacman -Q claude-desktop | awk '{print $2}')
        [ "$now" = "$ST_VERSION" ] || write_state pacman-repo "$now"
        ok "already up to date ($cur)"; return 0
      fi
      say "Claude Desktop $VERSION is available (installed: $cur); it arrives through a full system upgrade"
      if have omarchy-update; then
        # Omarchy blocks direct `pacman -Syu` (omarchy-update-pacman-guard); its own
        # entrypoint does snapshots, keyrings and migrations, so use it, never bypass it.
        info "Omarchy manages system upgrades: running omarchy update"
        omarchy-update || die "omarchy update failed; rerun it, then: $TOOL status"
      else
        as_root pacman -Syu --noconfirm >&2
      fi
      write_state pacman-repo "$(pacman -Q claude-desktop | awk '{print $2}')"
      if [ "$(vercmp "$(pacman_ver)" "$VERSION")" -lt 0 ]; then
        warn "your pacman repository still ships $(pacman_ver); Anthropic has released $VERSION"
        info "it will arrive when the repository updates, or build it now: $TOOL install --method pacman-build"
        return 0
      fi ;;
    pacman-build|generic)
      ensure_tools
      select_release "$DEB_ARCH" ""
      if [ "$VERSION" = "$ST_VERSION" ]; then ok "already up to date ($VERSION)"; return 0; fi
      say "Updating $ST_VERSION -> $VERSION"
      METHOD=$ST_METHOD DEPS=0
      if [ "$ST_METHOD" = generic ]; then install_generic; else install_pacman_build; fi ;;
  esac
  ok "Claude Desktop is up to date"
}

linux_verify() {
  detect_linux; check_libc; deps_for_family; ensure_tools
  obtain_deb
  ok "Claude Desktop $VERSION verified: $DEB"
  cp "$DEB" "./${DEB##*/}" && info "saved ./${DEB##*/}"
}

# ----------------------------------------------------------------------------
# macOS
# ----------------------------------------------------------------------------
mac_app_dir() { if [ "$USER_MODE" = 1 ]; then echo "$HOME/Applications"; else echo /Applications; fi; }

mac_direct() {
  local url zip app dest signer
  say "Fetching the official macOS release feed"
  fetch "$MAC_FEED" "$WORK/RELEASES.json"
  url=$(tr -d '\n' < "$WORK/RELEASES.json" | grep -o '"url":"[^"]*"' | head -n1 | sed 's/^"url":"//; s/"$//')
  case "$url" in "$MAC_URL_PREFIX"*.zip) ;; *) die "unexpected download URL in release feed: ${url:-none}" ;; esac
  case "$url" in *[!A-Za-z0-9:/._-]*) die "unsafe characters in release URL" ;; esac
  zip="$WORK/Claude.zip"
  say "Downloading $url"
  fetch "$url" "$zip" progress
  ditto -x -k "$zip" "$WORK/x"
  app="$WORK/x/Claude.app"
  [ -d "$app" ] || die "archive did not contain Claude.app"
  codesign --verify --deep --strict "$app" 2>/dev/null || die "code signature verification FAILED"
  signer=$(codesign -dv --verbose=2 "$app" 2>&1 | sed -n 's/^Authority=//p' | head -n1)
  case "$signer" in "Developer ID Application: Anthropic"*) ;; *) die "unexpected signer: ${signer:-none}" ;; esac
  spctl --assess --type execute "$app" 2>/dev/null || die "Gatekeeper rejected the app (not notarized?)"
  ok "signed by: $signer (notarized)"
  dest=$(mac_app_dir); mkdir -p "$dest" 2>/dev/null || true
  if pgrep -xq Claude 2>/dev/null; then warn "Claude is running; quit it if the update does not take effect"; fi
  if [ -w "$dest" ]; then rm -rf "$dest/Claude.app"; ditto "$app" "$dest/Claude.app"
  else sudo rm -rf "$dest/Claude.app"; sudo ditto "$app" "$dest/Claude.app"; fi
  ok "installed $dest/Claude.app (it keeps itself up to date)"
}

mac_main() {
  local v major
  v=$(sw_vers -productVersion); major=${v%%.*}
  [ "$major" -ge 13 ] || die "Claude Desktop needs macOS 13 Ventura or newer (found $v)"
  case "$METHOD" in auto|brew|direct) ;; *) die "unknown --method for macOS: $METHOD" ;; esac
  if [ "$METHOD" = auto ]; then if have brew && [ "$USER_MODE" = 0 ]; then METHOD=brew; else METHOD=direct; fi; fi
  if [ "$DRY_RUN" = 1 ]; then say "macOS $v ($DEB_ARCH) -> method: $METHOD"; exit 0; fi
  case "$CMD" in
    install|update)
      if [ "$METHOD" = brew ]; then
        if brew list --cask claude >/dev/null 2>&1; then brew upgrade --cask claude || true; else brew install --cask claude; fi
      else mac_direct; fi
      ok "Open Claude from Launchpad or /Applications" ;;
    uninstall)
      if have brew && brew list --cask claude >/dev/null 2>&1; then brew uninstall --cask claude
      else
        local d; d=$(mac_app_dir)
        [ -d "$d/Claude.app" ] || die "Claude.app not found in $d"
        if [ -w "$d" ]; then rm -rf "$d/Claude.app"; else sudo rm -rf "$d/Claude.app"; fi
      fi
      ok "removed. Settings remain in ~/Library/Application Support/Claude" ;;
    status)
      local a; a="$(mac_app_dir)/Claude.app/Contents/Info.plist"
      printf 'installed : %s\n' "$( [ -f "$a" ] && defaults read "${a%.plist}" CFBundleShortVersionString 2>/dev/null || echo no)" ;;
    verify|fix-cowork|emit-pkgbuild) die "'$CMD' is a Linux-only command" ;;
  esac
}

# ----------------------------------------------------------------------------
main() {
  case "$OS" in
    Darwin) mac_main ;;
    Linux)
      case "$CMD" in
        install) linux_install ;;
        update) linux_update ;;
        uninstall) linux_uninstall ;;
        status) linux_status ;;
        verify) linux_verify ;;
        fix-cowork) detect_linux; fix_cowork ;;
        emit-pkgbuild) need gpg; emit_pkgbuild "$EMIT_DIR" "$PIN_VERSION" ;;
      esac ;;
    MINGW*|MSYS*|CYGWIN*)
      die "on Windows run in PowerShell:  irm https://raw.githubusercontent.com/iemafzalhassan/claude-desktop-anywhere/main/install.ps1 | iex" ;;
    *) die "unsupported OS: $OS" ;;
  esac
}
main
