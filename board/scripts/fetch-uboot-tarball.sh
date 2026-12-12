#!/bin/bash
# fetch-uboot-tarball.sh VERSION OUTPUT
#
# Get u-boot-VERSION.tar.bz2 for the board build-uboot.sh scripts, which run at
# post-image time outside Buildroot's download machinery. Their own cache lives
# under images/, which a clean build (Jenkins) wipes, so every build used to
# depend on ftp.denx.de being up.
#
# 1. Buildroot's download dir (dl/uboot/, where the uboot package keeps the
#    same tarball): persistent across builds.
# 2. Otherwise ftp.denx.de, then the sources.buildroot.net backup mirror.
# A copy that does not match Buildroot's boot/uboot/uboot.hash (when it knows
# the version) is rejected. A good download is stored in dl/uboot/ for the
# next build.
set -eu
V=$1
OUT=$2
F="u-boot-${V}.tar.bz2"
EXT=${BR2_EXTERNAL_REGLINUX_PATH:-$(cd "$(dirname "$0")/../.." && pwd)}
DL="${EXT}/buildroot/dl/uboot"
want=$(awk -v f="$F" '$1 == "sha256" && $3 == f { print $2 }' "${EXT}/buildroot/boot/uboot/uboot.hash" 2>/dev/null || true)

good() {
	[ -s "$1" ] || return 1
	[ -z "$want" ] && return 0
	[ "$(sha256sum "$1" | cut -d' ' -f1)" = "$want" ]
}

if good "${DL}/${F}"; then
	cp "${DL}/${F}" "${OUT}"
	exit 0
fi

for m in https://ftp.denx.de/pub/u-boot https://sources.buildroot.net/uboot http://sources.buildroot.net/uboot; do
	rm -f "${OUT}.part"
	if wget -q --timeout=30 --tries=2 -O "${OUT}.part" "${m}/${F}" && good "${OUT}.part"; then
		mv "${OUT}.part" "${OUT}"
		if mkdir -p "${DL}" 2>/dev/null && cp "${OUT}" "${DL}/${F}.$$" 2>/dev/null; then
			mv "${DL}/${F}.$$" "${DL}/${F}"
		fi
		echo "fetch-uboot-tarball: ${F} from ${m}"
		exit 0
	fi
	echo "fetch-uboot-tarball: ${m}/${F} failed" >&2
done
rm -f "${OUT}.part"
exit 1
