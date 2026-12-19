#!/bin/sh
grep -oPm1 "project\([^)]*VERSION\s+\K[^ ]+" "$(dirname "$0")/CMakeLists.txt"