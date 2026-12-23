#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Copyright (C) 2026 Jaka
#
# Build a "build-essential" package that keeps GNU coreutils.
#
# Ubuntu 25.10 and later ship the Rust coreutils (uutils) by default, and the archive's build-essential
# depends on coreutils-from-uutils. This script builds a drop-in replacement that has exactly the same
# dependencies as the archive's build-essential, except that coreutils-from-gnu replaces coreutils-from-uutils.
# The package is empty (it only carries the dependency list) and is named build-essential, so tools that
# check for it, like dpkg-checkbuilddeps ("build-essential:native"), are satisfied.
#
#   ./build.sh            builds ./out/build-essential_<version>+gnu1_<arch>.deb
#   REVISION=2 ./build.sh bump the "+gnu<N>" suffix when you rebuild the same archive version
#   MAINTAINER="Your Name <you@example.com>" ./build.sh    put your own name in the package
#                         (the address needs a domain with a dot, or dpkg warns "single label domain")
#
# Needs: equivs (sudo apt install equivs) and an Ubuntu system whose apt knows build-essential.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
out="$here/out"
revision="${REVISION:-1}"
maintainer="${MAINTAINER:-build-essentials <build@example.org>}"
arch="$(dpkg --print-architecture)"

# the version in the archive (not a locally installed stand-in): the first madison line that comes from a mirror.
# (awk reads to the end on purpose: exiting early would give apt-cache a broken pipe, which "set -o pipefail" counts as an error)
archive_version=$(apt-cache madison build-essential | awk '/http/ && !v {v = $3} END {print v}')
[ -n "$archive_version" ] || {
    echo "ERROR: apt does not know build-essential (run apt update, or use an Ubuntu system)" >&2
    exit 1
}

# the archive package's Depends line, with the Rust coreutils swapped for the GNU ones
depends=$(apt-cache show "build-essential=$archive_version" | awk '/^Depends:/ && !d {sub(/^Depends: /, ""); d = $0} END {print d}')
[ -n "$depends" ] || {
    echo "ERROR: could not read the Depends of build-essential $archive_version" >&2
    exit 1
}
case "$depends" in
*coreutils-from-uutils*) depends=${depends//coreutils-from-uutils/coreutils-from-gnu} ;;
*coreutils-from-gnu*) ;;
*) depends="$depends, coreutils-from-gnu" ;;
esac

version="${archive_version}+gnu${revision}"
echo "== archive build-essential: $archive_version"
echo "== building:                $version ($arch)"
echo "== Depends:                 $depends"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cat >"$work/control" <<CONTROL
Section: devel
Priority: optional
Package: build-essential
Version: $version
Maintainer: $maintainer
Architecture: $arch
Multi-Arch: no
Depends: $depends
Description: build-essential that keeps GNU coreutils
 Same dependencies as the archive package, but with coreutils-from-gnu
 instead of coreutils-from-uutils.
CONTROL
# Architecture must be the real one and Multi-Arch must be "no": only then does dpkg-checkbuilddeps accept
# the "build-essential:native" dependency that dpkg adds to every package build.

mkdir -p "$out"
(cd "$work" && equivs-build control >/dev/null)
mv "$work"/build-essential_"${version}"_"${arch}".deb "$out/"
deb="$out/build-essential_${version}_${arch}.deb"
echo "== created $deb"
# run inside out/ so SHA256SUMS lists the plain file name and "sha256sum -c" works after a download
(cd "$out" && sha256sum "$(basename "$deb")" | tee SHA256SUMS)
