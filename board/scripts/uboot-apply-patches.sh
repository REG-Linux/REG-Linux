#!/bin/bash
# Apply U-Boot patch dirs to a source tree, for the boards' build-uboot.sh.
#
# Usage: uboot-apply-patches.sh SRC_DIR PATCH_DIR...
#
# Each PATCH_DIR's *.patch is applied in glob order, the dirs in the order
# given; a missing dir is skipped. Shared patches live in
# board/reglinux/uboot_patches/<topic>, outside every BR2_GLOBAL_PATCH_DIR.
# A patch that does not apply stops the build with its log.
set -euo pipefail

if [ "$#" -lt 1 ]; then
    echo "Usage: $0 SRC_DIR PATCH_DIR..." >&2
    exit 1
fi

src=$1
shift

for dir in "$@"; do
    [ -d "${dir}" ] || continue
    for patch in "${dir}"/*.patch; do
        [ -e "${patch}" ] || continue
        echo "Applying patch: ${patch}"
        if ! log="$(patch -d "${src}" -p1 < "${patch}" 2>&1)"; then
            echo "Patch ${patch} failed; log follows:"
            echo "${log}"
            exit 1
        fi
    done
done
