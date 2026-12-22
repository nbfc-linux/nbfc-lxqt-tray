#!/bin/bash

set -e
export DEBIAN_FRONTEND=noninteractive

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

apt update

# A panel plugin must link the same Qt as the panel process that loads it
# (a Qt6 plugin cannot be dlopen'ed by a Qt5 panel). Pick the Qt dev
# packages -- and the runtime Depends below -- to match the panel: Qt6 where
# the distribution's lxqt-panel is Qt6, Qt5 where it is Qt5 (bookworm/jammy).
apt install -y --no-install-recommends lxqt-panel
if apt-cache depends lxqt-panel 2>/dev/null | grep -q libqt6core; then
  QT_DEV_PKGS='qt6-base-dev libqt6opengl6-dev'
  QT_RUN_PKG=libqt6widgets6
else
  QT_DEV_PKGS='qtbase5-dev libqt5opengl5-dev'
  QT_RUN_PKG=libqt5widgets5
fi

apt install -y --no-install-recommends \
  ca-certificates \
  dpkg-dev \
  git \
  cmake \
  g++ \
  lxqt-panel \
  $QT_DEV_PKGS \
  libgl-dev

# With an argument, build that source tree instead of cloning from GitHub.
if [ $# -ge 1 ]; then
  [ -d "$1" ] || { echo "Not a directory: $1"; exit 1; }
  SRC="$1"
else
  rm -rf nbfc-lxqt-tray
  git clone https://github.com/nbfc-linux/nbfc-lxqt-tray
  SRC=nbfc-lxqt-tray
fi

cd "$SRC"

VERSION=$(./get_version.sh)

DEST_DIR=/tmp/nbfc-lxqt-tray.deb
rm -rf "$DEST_DIR"
mkdir -p "$DEST_DIR/DEBIAN"

cmake -B build -DCMAKE_INSTALL_PREFIX=/usr
cmake --build build
DESTDIR="$DEST_DIR" cmake --install build

# fix: lintian E: unstripped-binary-or-object -- strip ELF binaries; strip refuses non-ELF files on its own.
find "$DEST_DIR" -type f -exec strip --strip-unneeded {} + 2>/dev/null || true

ARCH=$(dpkg --print-architecture)

# fix: lintian E: extended-description-is-empty + W: unknown-section lxqt --
# add an extended description paragraph and use the known section x11.
cat > "$DEST_DIR/DEBIAN/control" <<'EOF'
Package: nbfc-lxqt-tray
Version: @VERSION@
Architecture: @ARCH@
Maintainer: Benjamin Abendroth <braph93@gmx.de>
Installed-Size: @INSTALLED_SIZE@
Depends: libc6, @QTRUN_PKG@, lxqt-panel
Section: x11
Priority: optional
Homepage: https://github.com/nbfc-linux/nbfc-lxqt-tray
Description: LXQt Panel Plugin for NBFC-Linux
 This package provides an LXQt panel plugin that displays the current
 notebook fan speeds and lets the user control them, using the nbfc-linux
 daemon as the backend that actually controls the fans.
EOF

INSTALLED_SIZE=$(find "$DEST_DIR" -type f -not -path "$DEST_DIR/DEBIAN/*" -printf '%s\n' | awk '{s+=$1} END {printf "%d\n", s/1024}')

sed -i \
  -e "s|@VERSION@|$VERSION|g" \
  -e "s|@ARCH@|$ARCH|g" \
  -e "s|@QTRUN_PKG@|$QT_RUN_PKG|g" \
  -e "s|@INSTALLED_SIZE@|$INSTALLED_SIZE|g" \
  "$DEST_DIR/DEBIAN/control"

mkdir -p "$DEST_DIR/usr/share/doc/nbfc-lxqt-tray"
# fix: lintian W: copyright-without-copyright-notice -- add the year.
cat > "$DEST_DIR/usr/share/doc/nbfc-lxqt-tray/copyright" <<'EOF'
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: nbfc-lxqt-tray
Source: https://github.com/nbfc-linux/nbfc-lxqt-tray

Files: *
Copyright: 2026 Benjamin Abendroth
License: GPL-3+
EOF

BUILD_DATE=$(date +%F)
# fix: lintian E: no-changelog -- ship a gzip-compressed debian changelog.
cat > "$DEST_DIR/usr/share/doc/nbfc-lxqt-tray/changelog" <<EOF
nbfc-lxqt-tray ($VERSION) stable; urgency=medium

  * Package built on $BUILD_DATE.

 -- Benjamin Abendroth <braph93@gmx.de>  $(date -R)
EOF
gzip -9 -n -f "$DEST_DIR/usr/share/doc/nbfc-lxqt-tray/changelog"

# md5sums sorted bytewise (LC_ALL=C) like fpm/Ruby.
(cd "$DEST_DIR" && find . -type f -not -path './DEBIAN/*' -printf '%P\n' | LC_ALL=C sort | while IFS= read -r f; do md5sum "$f"; done) > "$DEST_DIR/DEBIAN/md5sums"

OUT_DIR="/root/$(basename "$0" .sh)/packages"
mkdir -p "$OUT_DIR"

PKG="$OUT_DIR/nbfc-lxqt-tray_${VERSION}_${ARCH}.deb"

dpkg-deb --build --root-owner-group "$DEST_DIR" "$PKG"

apt install -y "$PKG"

test -f /usr/share/lxqt/lxqt-panel/nbfc.desktop
