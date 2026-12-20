#!/bin/bash

set -e

cd "$(dirname "$0")"

osr=/etc/os-release; [ -r "$osr" ] || osr=/usr/lib/os-release
[ -r "$osr" ] || { echo "Unsupported OS"; exit 1; }
. "$osr"
case " ${ID:-} ${ID_LIKE:-} " in
  *debian*|*ubuntu*)  family=debian ;;  # Mint 21: ID_LIKE=ubuntu without debian
  *fedora*)           family=fedora ;;
  *opensuse*)         family=opensuse ;;
  *arch*)             family=arch ;;
  *)                  echo "Unsupported OS"; exit 1 ;;
esac

# makepkg and git run as nobody and need an accessible cwd -> work in /tmp

cd /tmp

pacman -Sy

pacman -S --noconfirm --needed \
  git \
  base-devel \
  cmake \
  qt6-base \
  lxqt-panel

# With an argument, build that source tree instead of cloning from GitHub.
if [ $# -ge 1 ]; then
  [ -d "$1" ] || { echo "Not a directory: $1"; exit 1; }
  SRC="$1"
  # makepkg runs as nobody and fetches the PKGBUILD's git+ source itself, so
  # hand it the local tree via git+file:// and let nobody own it. Note that
  # git only sees the tree's committed HEAD, not uncommitted changes.
  chown -R nobody "$SRC"
  sed -i "s|git+\${url}\.git|git+file://$SRC|" "$SRC/pkgbuilds/nbfc-lxqt-tray-git/PKGBUILD"
else
  rm -rf nbfc-lxqt-tray
  runuser -u nobody -- git clone https://github.com/nbfc-linux/nbfc-lxqt-tray
  SRC=nbfc-lxqt-tray
fi

cd "$SRC/pkgbuilds/nbfc-lxqt-tray-git"

runuser -u nobody -- makepkg -d

PKG=$(ls | grep pkg.tar.zst | grep -v debug)

OUT_DIR="/root/$(basename "$0" .sh)/packages"
mkdir -p "$OUT_DIR"

cp "$PKG" "$OUT_DIR"/

pacman -U --noconfirm "$OUT_DIR/$PKG"

test -f /usr/share/lxqt/lxqt-panel/nbfc.desktop
