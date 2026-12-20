#!/bin/bash

set -e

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

apt install -y --no-install-recommends \
  ca-certificates \
  dpkg-dev \
  git \
  cmake \
  g++ \
  lxqt-panel \
  qt6-base-dev \
  libqt6opengl6-dev \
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

find $DEST_DIR -type f | while IFS= read -r f; do
  if [ "$(head -c 4 "$f" | od -An -tx1 | tr -d ' \n')" = "7f454c46" ]; then strip --strip-unneeded "$f"; fi
done

ARCH=$(dpkg --print-architecture)

cat > "$DEST_DIR/DEBIAN/control" <<'EOF'
Package: nbfc-lxqt-tray
Version: @VERSION@
Architecture: @ARCH@
Maintainer: Benjamin Abendroth <braph93@gmx.de>
Installed-Size: @INSTALLED_SIZE@
Depends: libc6, libqt6widgets6, lxqt-panel
Section: lxqt
Priority: optional
Homepage: https://github.com/nbfc-linux/nbfc-lxqt-tray
Description: LXQt Panel Plugin for NBFC-Linux
EOF

INSTALLED_SIZE=$(find "$DEST_DIR" -type f -not -path "$DEST_DIR/DEBIAN/*" -printf '%s\n' | awk '{s+=$1} END {printf "%d\n", s/1024}')

sed -i \
  -e "s|@VERSION@|$VERSION|g" \
  -e "s|@ARCH@|$ARCH|g" \
  -e "s|@INSTALLED_SIZE@|$INSTALLED_SIZE|g" \
  "$DEST_DIR/DEBIAN/control"

mkdir -p "$DEST_DIR/usr/share/doc/nbfc-lxqt-tray"
cat > "$DEST_DIR/usr/share/doc/nbfc-lxqt-tray/copyright" <<'EOF'
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: nbfc-lxqt-tray
Source: https://github.com/nbfc-linux/nbfc-lxqt-tray

Files: *
Copyright: Benjamin Abendroth
License: GPL-3+
EOF

# md5sums sorted bytewise (LC_ALL=C) like fpm/Ruby.
(cd "$DEST_DIR" && find . -type f -not -path './DEBIAN/*' -printf '%P\n' | LC_ALL=C sort | while IFS= read -r f; do md5sum "$f"; done) > "$DEST_DIR/DEBIAN/md5sums"

OUT_DIR="/root/$(basename "$0" .sh)/packages"
mkdir -p "$OUT_DIR"

PKG="$OUT_DIR/nbfc-lxqt-tray_${VERSION}_${ARCH}.deb"

dpkg-deb --build --root-owner-group "$DEST_DIR" "$PKG"

apt install -y "$PKG"