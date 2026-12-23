#!/bin/sh

set -e

PROJECT=nbfc-lxqt-tray
FAMILY=fedora
REPO=https://github.com/nbfc-linux/nbfc-lxqt-tray

die() {
  echo "$0: $1" >&2
  exit 1
}

usage() {
  cat <<EOF
Usage: $0 [OPTION]...

Builds the $PROJECT package for the $FAMILY family.

Options:
  --source <DIR>       Build the source tree in <DIR> instead of cloning
                       $REPO. The tree is copied into the build directory;
                       the original is never modified.
  --package-dir <DIR>  Copy the built package to <DIR>
                       (default: current working directory).
  --no-os-check        Build even when the OS is not of the $FAMILY family.
  --install            Install the built package after building.
  --test               Test the installed package (requires --install).
  --help               Show this help and exit.
EOF
}

SOURCE=
PACKAGE_DIR=$(pwd)
OS_CHECK=yes
INSTALL=
TEST=

while [ $# -gt 0 ]; do
  case "$1" in
    --help)
      usage
      exit 0
      ;;
    --source=*)
      SOURCE=${1#--source=}
      ;;
    --source)
      [ $# -ge 2 ] || die "--source needs a value"
      SOURCE=$2
      shift
      ;;
    --package-dir=*)
      PACKAGE_DIR=${1#--package-dir=}
      ;;
    --package-dir)
      [ $# -ge 2 ] || die "--package-dir needs a value"
      PACKAGE_DIR=$2
      shift
      ;;
    --no-os-check)
      OS_CHECK=no
      ;;
    --install)
      INSTALL=yes
      ;;
    --test)
      TEST=yes
      ;;
    *)
      die "unknown option: $1 (see --help)"
      ;;
  esac
  shift
done

if [ -n "$TEST" ] && [ -z "$INSTALL" ]; then
  die "--test requires --install"
fi

# A relative --package-dir must resolve against the caller's cwd; the script
# cd's into the build directory before delivering, so normalize here.
case "$PACKAGE_DIR" in
  /*) ;;
  *) PACKAGE_DIR="$(pwd)/$PACKAGE_DIR" ;;
esac

if [ "$(id -u)" -ne 0 ]; then
  die "must run as root"
fi

if [ "$OS_CHECK" = yes ]; then
  osr=/etc/os-release
  [ -r "$osr" ] || osr=/usr/lib/os-release
  [ -r "$osr" ] || die "cannot read os-release; use --no-os-check"
  . "$osr"
  case " ${ID:-} ${ID_LIKE:-} " in
    *fedora*) ;;
    *) die "not a fedora-family system; use --no-os-check" ;;
  esac
fi

BUILD_DIR="${TMPDIR:-/tmp}/${PROJECT}.${FAMILY}.build"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

SRC="$BUILD_DIR/src"



dnf install -y --setopt=install_weak_deps=False \
  git \
  gcc \
  rpmbuild

dnf install -y --setopt=install_weak_deps=False \
  cmake \
  gcc-c++ \
  lxqt-panel-devel \
  qt6-qtbase-devel

# Source tree: --source copies it into the build directory (the original is
# never modified); without --source the project is cloned from GitHub.
if [ -n "$SOURCE" ]; then
  [ -d "$SOURCE" ] || die "not a directory: $SOURCE"
  cp -a "$SOURCE" "$SRC"
else
  git clone "$REPO" "$SRC"
fi

cd "$SRC"

VERSION=$(./get_version.sh)

cmake -B build -DCMAKE_INSTALL_PREFIX=/usr
cmake --build build

RPM_TOPDIR="$BUILD_DIR/nbfc-lxqt-tray.rpm"
rm -rf "$RPM_TOPDIR"
mkdir -p "$RPM_TOPDIR"/BUILD "$RPM_TOPDIR"/RPMS "$RPM_TOPDIR"/SOURCES "$RPM_TOPDIR"/SPECS "$RPM_TOPDIR"/SRPMS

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

mkdir -p "$PACKAGE_DIR"
rm -f "$PACKAGE_DIR"/nbfc-lxqt-tray-*.rpm

rpmbuild --define "_topdir $RPM_TOPDIR" -bb "$RPM_TOPDIR/SPECS/nbfc-lxqt-tray.spec"

cp "$RPM_TOPDIR"/RPMS/*/nbfc-lxqt-tray-$VERSION-1.*.rpm "$PACKAGE_DIR"/

if [ -n "$INSTALL" ]; then
  dnf install -y --setopt=tsflags= "$PACKAGE_DIR"/nbfc-lxqt-tray-*.rpm
fi
if [ -n "$TEST" ]; then
  test -f /usr/share/lxqt/lxqt-panel/nbfc.desktop
fi
