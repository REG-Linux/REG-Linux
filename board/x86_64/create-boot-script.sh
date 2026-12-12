#!/bin/bash

# HOST_DIR = host dir
# BOARD_DIR = board specific dir
# BUILD_DIR = base dir/build
# BINARIES_DIR = images dir
# TARGET_DIR = target dir
# REGLINUX_BINARIES_DIR = reglinux binaries sub directory

HOST_DIR=$1
BOARD_DIR=$2
BUILD_DIR=$3
BINARIES_DIR=$4
TARGET_DIR=$5
REGLINUX_BINARIES_DIR=$6

# BOARD_DIR is e.g. /path/to/REG-Linux/board/x86_64
# MOK key lives in package/boot/reglinux-shim-signed/ relative to project root
REGLINUX_ROOT="$(cd "${BOARD_DIR}/../.." && pwd)"
MOK_KEY="${REGLINUX_ROOT}/package/boot/reglinux-shim-signed/reglinux-mok.key"
MOK_CER="${REGLINUX_ROOT}/package/boot/reglinux-shim-signed/reglinux-mok.cer"
MOK_DER="${REGLINUX_ROOT}/package/boot/reglinux-shim-signed/reglinux-mok.der"

mkdir -p "${REGLINUX_BINARIES_DIR}/boot/boot/grub"    || exit 1
mkdir -p "${REGLINUX_BINARIES_DIR}/boot/EFI/BOOT"     || exit 1
mkdir -p "${REGLINUX_BINARIES_DIR}/boot/EFI/reglinux" || exit 1

# Kernel, initrd, and root filesystem
# Sign kernel with MOK key for Secure Boot (GRUB's shim_lock verifier requires it)
if [ -f "${MOK_KEY}" ] && [ -x "${HOST_DIR}/bin/sbsign" ]; then
    echo "Signing kernel with MOK key" >&2
    "${HOST_DIR}/bin/sbsign" --key "${MOK_KEY}" --cert "${MOK_CER}" \
        --output "${REGLINUX_BINARIES_DIR}/boot/boot/linux" \
        "${BINARIES_DIR}/bzImage" || exit 1
else
    cp "${BINARIES_DIR}/bzImage" "${REGLINUX_BINARIES_DIR}/boot/boot/linux" || exit 1
fi
cp "${BINARIES_DIR}/rootfs.cpio.lz4" "${REGLINUX_BINARIES_DIR}/boot/boot/initrd.lz4"      || exit 1
cp "${BINARIES_DIR}/rootfs.squashfs" "${REGLINUX_BINARIES_DIR}/boot/boot/reglinux.update"  || exit 1
cp "${BINARIES_DIR}/modules"         "${REGLINUX_BINARIES_DIR}/boot/boot/modules.update"   || exit 1
cp "${BINARIES_DIR}/firmware"        "${REGLINUX_BINARIES_DIR}/boot/boot/firmware.update"  || exit 1
cp "${BINARIES_DIR}/rescue"          "${REGLINUX_BINARIES_DIR}/boot/boot/rescue.update"    || exit 1

# GRUB configuration (same file for BIOS and EFI)
# BIOS GRUB prefix: (hd0,gpt2)/boot/grub -> /boot/grub/grub.cfg on FAT32
# EFI GRUB prefix: /EFI/BOOT -> /EFI/BOOT/grub.cfg on FAT32
cp "${BOARD_DIR}/boot/grub.cfg" "${REGLINUX_BINARIES_DIR}/boot/boot/grub/"  || exit 1
cp "${BOARD_DIR}/boot/grub.cfg" "${REGLINUX_BINARIES_DIR}/boot/EFI/BOOT/"   || exit 1

# GRUB EFI binaries (built by buildroot)
# Sign with MOK key for Secure Boot using sbsign (PE Authenticode for shim)
SBSIGN="${HOST_DIR}/bin/sbsign"
if [ -f "${MOK_KEY}" ] && [ -n "${SBSIGN}" ] && [ -x "${SBSIGN}" ]; then
    echo "Signing GRUB EFI binaries with MOK key (sbsign)" >&2
    "${SBSIGN}" --key "${MOK_KEY}" --cert "${MOK_CER}" \
        --output "${REGLINUX_BINARIES_DIR}/boot/EFI/reglinux/grubx64.efi" \
        "${BINARIES_DIR}/efi-part/EFI/BOOT/bootx64.efi" || exit 1
    "${SBSIGN}" --key "${MOK_KEY}" --cert "${MOK_CER}" \
        --output "${REGLINUX_BINARIES_DIR}/boot/EFI/reglinux/grubia32.efi" \
        "${BINARIES_DIR}/efi-part/EFI/BOOT/bootia32.efi" || exit 1
else
    echo "WARNING: sbsign not found or MOK key missing, GRUB unsigned (Secure Boot will require MOK enrollment)" >&2
    cp "${BINARIES_DIR}/efi-part/EFI/BOOT/bootx64.efi"  "${REGLINUX_BINARIES_DIR}/boot/EFI/reglinux/grubx64.efi"  || exit 1
    cp "${BINARIES_DIR}/efi-part/EFI/BOOT/bootia32.efi" "${REGLINUX_BINARIES_DIR}/boot/EFI/reglinux/grubia32.efi" || exit 1
fi

# Shim (Microsoft-signed) -> chains to grubx64.efi / grubia32.efi
cp "${BINARIES_DIR}/shim-signed/shimx64.efi"  "${REGLINUX_BINARIES_DIR}/boot/EFI/reglinux/"             || exit 1
cp "${BINARIES_DIR}/shim-signed/shimx64.efi"  "${REGLINUX_BINARIES_DIR}/boot/EFI/reglinux/bootx64.efi"  || exit 1
cp "${BINARIES_DIR}/shim-signed/mmx64.efi"    "${REGLINUX_BINARIES_DIR}/boot/EFI/reglinux/"             || exit 1
cp "${BINARIES_DIR}/shim-signed/shimia32.efi" "${REGLINUX_BINARIES_DIR}/boot/EFI/reglinux/"             || exit 1
cp "${BINARIES_DIR}/shim-signed/shimia32.efi" "${REGLINUX_BINARIES_DIR}/boot/EFI/reglinux/bootia32.efi" || exit 1
cp "${BINARIES_DIR}/shim-signed/mmia32.efi"   "${REGLINUX_BINARIES_DIR}/boot/EFI/reglinux/"             || exit 1

# MOK certificate for enrollment (DER format required by shim/MOK Manager)
cp "${MOK_DER}" "${REGLINUX_BINARIES_DIR}/boot/EFI/reglinux/reglinux-mok.cer" 2>/dev/null || true

# EFI boot manager entries (created by fb*.efi if missing)
( printf '\xFF\xFE' ; iconv -t UCS-2 < "${BOARD_DIR}/boot/bootx64.csv" )  > "${REGLINUX_BINARIES_DIR}/boot/EFI/reglinux/BOOTX64.CSV"  || exit 1
( printf '\xFF\xFE' ; iconv -t UCS-2 < "${BOARD_DIR}/boot/bootia32.csv" ) > "${REGLINUX_BINARIES_DIR}/boot/EFI/reglinux/BOOTIA32.CSV" || exit 1

# Fallback boot path (removable media / first boot)
# https://github.com/rhboot/shim/blob/main/README.fallback
# Shim looks for grubx64.efi in the same directory as itself
cp "${BINARIES_DIR}/shim-signed/shimx64.efi"  "${REGLINUX_BINARIES_DIR}/boot/EFI/BOOT/BOOTX64.EFI"  || exit 1
cp "${BINARIES_DIR}/shim-signed/mmx64.efi"    "${REGLINUX_BINARIES_DIR}/boot/EFI/BOOT/"             || exit 1
cp "${BINARIES_DIR}/shim-signed/fbx64.efi"    "${REGLINUX_BINARIES_DIR}/boot/EFI/BOOT/"             || exit 1
cp "${BINARIES_DIR}/shim-signed/shimia32.efi" "${REGLINUX_BINARIES_DIR}/boot/EFI/BOOT/BOOTIA32.EFI" || exit 1
cp "${BINARIES_DIR}/shim-signed/mmia32.efi"   "${REGLINUX_BINARIES_DIR}/boot/EFI/BOOT/"             || exit 1
cp "${BINARIES_DIR}/shim-signed/fbia32.efi"   "${REGLINUX_BINARIES_DIR}/boot/EFI/BOOT/"             || exit 1
# Signed GRUB must also be in EFI/BOOT/ for fallback shim to find it
cp "${REGLINUX_BINARIES_DIR}/boot/EFI/reglinux/grubx64.efi"  "${REGLINUX_BINARIES_DIR}/boot/EFI/BOOT/" || exit 1
cp "${REGLINUX_BINARIES_DIR}/boot/EFI/reglinux/grubia32.efi" "${REGLINUX_BINARIES_DIR}/boot/EFI/BOOT/" || exit 1

# MOK cert at top level for easy enrollment (DER format required by shim)
cp "${MOK_DER}" "${REGLINUX_BINARIES_DIR}/boot/ENROLL_THIS_KEY_IN_MOKMANAGER.cer" 2>/dev/null || true

exit 0
