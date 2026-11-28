#!/usr/bin/env bash
# Runs inside a distro container (as root): prepares the bare image, installs
# Claude Desktop with install.sh, checks the result, then uninstalls.
#   usage: container-test.sh [extra install.sh args...]
# Set CDA_DEB=/path/to.deb to reuse a local download (it is still verified).
set -euo pipefail
src=$(cd "$(dirname "$0")/.." && pwd)

# shellcheck disable=SC1091
. /etc/os-release
echo "::group::prepare $PRETTY_NAME"
case " $ID ${ID_LIKE:-} " in
  *" debian "*|*" ubuntu "*) apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl ca-certificates gpg xz-utils >/dev/null ;;
  *" arch "*) pacman -Syu --noconfirm --needed curl gnupg >/dev/null ;;
  *" fedora "*|*" rhel "*) dnf install -y -q --allowerasing curl gnupg2 xz findutils >/dev/null ;;
  *" suse "*|*" opensuse "*) zypper -q --non-interactive install curl gpg2 xz gzip >/dev/null ;;
esac
echo "::endgroup::"

args=("$@")
[ -n "${CDA_DEB:-}" ] && args+=(--deb "$CDA_DEB")

bash "$src/install.sh" install "${args[@]}"

echo "== checks"
bin=$(command -v claude-desktop || true)
[ -n "$bin" ] || { echo "FAIL: claude-desktop not on PATH"; exit 1; }
real=$(readlink -f "$bin")
echo "binary: $real"
missing=$(LD_LIBRARY_PATH="${real%/*}" ldd "$real" | awk '/not found/{print $1}')
[ -z "$missing" ] || { echo "FAIL: unresolved libraries: $missing"; exit 1; }
sandbox="${real%/*}/chrome-sandbox"
[ -u "$sandbox" ] || { echo "FAIL: chrome-sandbox is not setuid"; exit 1; }
desktop=""
for d in /usr/share/applications /usr/local/share/applications; do
  [ -f "$d/com.anthropic.Claude.desktop" ] && desktop="$d/com.anthropic.Claude.desktop"
done
[ -n "$desktop" ] || { echo "FAIL: no desktop entry"; exit 1; }
grep -q '^Exec=.*claude-desktop' "$desktop" || { echo "FAIL: desktop entry has no Exec"; exit 1; }
mime=""
for d in /usr/share/mime/packages /usr/local/share/mime/packages; do
  [ -f "$d/com.anthropic.Claude.xml" ] && mime=1
done
[ -n "$mime" ] || { echo "FAIL: MIME types not registered"; exit 1; }
echo "desktop: $desktop"
if getent passwd | grep -q '^cda-build-'; then echo "FAIL: temporary build user was not removed"; exit 1; fi
claude-desktop-anywhere status
echo "PASS install"

claude-desktop-anywhere uninstall
if command -v claude-desktop >/dev/null; then echo "FAIL: still installed after uninstall"; exit 1; fi
echo "PASS uninstall"
