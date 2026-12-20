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

dnf install -y --setopt=install_weak_deps=False \
  git \
  gcc \
  rpmbuild

dnf install -y --setopt=install_weak_deps=False \
  cmake \
  gcc-c++ \
  lxqt-panel-devel \
  qt6-qtbase-devel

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

cmake -B build -DCMAKE_INSTALL_PREFIX=/usr
cmake --build build

RPM_TOPDIR=/tmp/nbfc-lxqt-tray.rpm
rm -rf "$RPM_TOPDIR"
mkdir -p "$RPM_TOPDIR"/{BUILD,RPMS,SOURCES,SPECS,SRPMS}

BUILDDIR="$PWD/build"

cat > "$RPM_TOPDIR/SPECS/nbfc-lxqt-tray.spec" <<'EOF'
Name:           nbfc-lxqt-tray
Version:        @VERSION@
Release:        1
Summary:        LXQt Panel Plugin for NBFC-Linux
AutoReqProv:    yes
License:        GPL-3.0-or-later
URL:            https://github.com/nbfc-linux/nbfc-lxqt-tray
Packager:       Benjamin Abendroth <braph93@gmx.de>
Requires:       lxqt-panel

%description
LXQt Panel Plugin for NBFC-Linux

%prep

%build

%install
DESTDIR=%{buildroot} cmake --install @BUILDDIR@
# fix: rpmlint W: unstripped-binary-or-object -- strip ELF binaries post-install.
find %{buildroot} -type f -exec strip --strip-unneeded {} + 2>/dev/null || true
# fix: rpmlint W: no-documentation -- give the rpm a standard docdir payload
# mirroring the deb (copyright + changelog.gz).
install -d -m 755 %{buildroot}%{_docdir}/%{name}
cat > %{buildroot}%{_docdir}/%{name}/copyright <<'CEOF'
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: nbfc-lxqt-tray
Source: https://github.com/nbfc-linux/nbfc-lxqt-tray

Files: *
Copyright: 2026 Benjamin Abendroth
License: GPL-3+
CEOF
cat > %{buildroot}%{_docdir}/%{name}/changelog <<CEOF
nbfc-lxqt-tray (@VERSION@) stable; urgency=medium

  * Package built on @BUILD_DATE@.

 -- Benjamin Abendroth <braph93@gmx.de>  @RFC2822_DATE@
CEOF
gzip -9 -n %{buildroot}%{_docdir}/%{name}/changelog

%files
%{_libdir}/lxqt-panel/libnbfc.so
/usr/share/nbfc-lxqt-tray/tray.ico
/usr/share/lxqt/lxqt-panel/nbfc.desktop
%{_docdir}/%{name}/*

%clean
EOF

sed -i \
  -e "s|@VERSION@|$VERSION|g" \
  -e "s|@BUILDDIR@|$BUILDDIR|g" \
  -e "s|@BUILD_DATE@|$(date +%F)|g" \
  -e "s|@RFC2822_DATE@|$(date -R)|g" \
  "$RPM_TOPDIR/SPECS/nbfc-lxqt-tray.spec"

cat >> "$RPM_TOPDIR/SPECS/nbfc-lxqt-tray.spec" <<EOF
%changelog
* $(LC_ALL=C date '+%a %b %d %Y') Benjamin Abendroth <braph93@gmx.de> - $VERSION-1
- Update to $VERSION
EOF

OUT_DIR="/root/$(basename "$0" .sh)/packages"
mkdir -p "$OUT_DIR"

rpmbuild --define "_topdir $RPM_TOPDIR" -bb "$RPM_TOPDIR/SPECS/nbfc-lxqt-tray.spec"

cp "$RPM_TOPDIR"/RPMS/*/*.rpm "$OUT_DIR"/

dnf install -y --setopt=tsflags= "$OUT_DIR"/nbfc-lxqt-tray-*.rpm

test -f /usr/share/lxqt/lxqt-panel/nbfc.desktop
