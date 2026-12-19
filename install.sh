#!/bin/sh

set -e

rm -rf build
cmake -B build -DCMAKE_INSTALL_PREFIX=/usr
cmake --build build
sudo cmake --install build
# DESTDIR="$pkgdir" cmake --install build