#!/bin/sh
#
# Refuse a prebuilt bundle this board cannot load.
#
# Usage: prebuilt-abi-check.sh <tarball> <board libc> <board GCC version> <board XORG7 y|n>
#
# scripts/linux/prebuild/prebuild.sh writes a "prebuilt.abi" member first in
# every bundle, from the .config of the board that built it:
#
#   board=s905gen3
#   libc=glibc
#   gcc=14.3.0
#   x11=n          (qt6 only: whether libQt6Gui links libX11)
#
# A bundle is refused when it was built for another libc, with a newer GCC
# (libstdc++ is only backward compatible: a GCC 16 binary can need
# GLIBCXX symbols GCC 14's library lacks) or against X11 on a board without
# XORG7. Bundles published before the stamp existed are let through.

tarball="$1"
libc="$2"
gcc="$3"
x11="$4"
name="$(basename "${tarball}")"

# First member, so --occurrence stops tar at once instead of decompressing
# the whole bundle
abi="$(tar -xOf "${tarball}" --occurrence=1 prebuilt.abi 2>/dev/null)" || abi=""
if [ -z "${abi}" ]; then
	echo "prebuilt: ${name} has no ABI stamp, not checked"
	exit 0
fi

get() {
	printf '%s\n' "${abi}" | sed -n "s/^$1=//p"
}

b_board="$(get board)"
b_libc="$(get libc)"
b_gcc="$(get gcc)"
b_x11="$(get x11)"

err=""
if [ -n "${b_libc}" ] && [ "${b_libc}" != "${libc}" ]; then
	err="${err}
  - built for ${b_libc}, this board uses ${libc}"
fi
if [ -n "${b_gcc}" ] && [ -n "${gcc}" ] && [ "${b_gcc%%.*}" -gt "${gcc%%.*}" ]; then
	err="${err}
  - built with GCC ${b_gcc}, this board has GCC ${gcc}: its libstdc++ is too old"
fi
if [ "${b_x11}" = y ] && [ "${x11}" != y ]; then
	err="${err}
  - linked against X11, this board has no XORG7"
fi

if [ -n "${err}" ]; then
	echo "ERROR: prebuilt ${name} (built on ${b_board:-?}) does not fit this board:${err}"
	echo "  Fix package/system/prebuilt-builders.txt, then rebuild the bundle with"
	echo "  scripts/linux/prebuild/prebuild.sh"
	exit 1
fi
echo "prebuilt: ${name} built on ${b_board:-?} (${b_libc} GCC ${b_gcc}), OK"
