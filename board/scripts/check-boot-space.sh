#!/bin/bash -e

# Fail when the boot partition of an image is too full for future upgrades.
# usage: check-boot-space.sh <host dir> <boot dir> <output dir>

HOST_DIR="$1"
BOOT_DIR="$2"
MB=1048576

# genimage writes it in the output dir; a board that formats its own
# (mangmi-sm8250) leaves it in the boot dir
BOOT_VFAT="$3/boot.vfat"
[ -f "${BOOT_VFAT}" ] || BOOT_VFAT="${BOOT_DIR}/boot.vfat"

# "  875 716 608 bytes free", the last line of mdir
free=$(MTOOLS_SKIP_CHECK=1 LC_ALL=C "${HOST_DIR}/bin/mdir" -i "${BOOT_VFAT}" :: | sed -n 's/ bytes free.*//p' | tr -cd '0-9')
if [ -z "${free}" ]; then
    echo "ERROR: could not read the free space of ${BOOT_VFAT}" >&2
    exit 1
fi

size=$(stat -c %s "${BOOT_VFAT}")

# The first upgrade stage writes these beside the installed ones. Same list as
# system-upgrade and S97update (REG-rescue).
staged=$(cd "${BOOT_DIR}" && find boot -type f -printf '%s %p\n' |
    awk '$2 ~ /boot\/firmware\.update|boot\/initrd\.|boot\/linux|boot\/modules\.update|boot\/rescue\.update/ { s += $1 } END { printf "%d", s }')

# The user's saved overlay, sized as system-save-overlay does
if [ "$((size / 1024))" -lt 1000000 ]; then
    overlay=$((40 * MB))
else
    overlay=$((100 * MB))
fi

# Later versions are bigger: 20%
growth=$(((size - free) / 5))

needed=$((staged + overlay + growth))

echo "boot partition: $((size / MB)) MB, $((free / MB)) MB free, $((needed / MB)) MB needed for upgrades" \
    "(second copy of the kernel and rescue files $((staged / MB)), saved overlay $((overlay / MB)), growth $((growth / MB)))"

if [ "${free}" -lt "${needed}" ]; then
    echo "ERROR: not enough free space on the boot partition for future upgrades: $(((needed - free) / MB + 1)) MB short." >&2
    echo "Remove files from it, or raise the size of boot.vfat: in the board's genimage.cfg, or BOOT_SIZE_MB in its create-boot-script.sh if it has one." >&2
    exit 1
fi
