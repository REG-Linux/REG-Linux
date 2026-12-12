#!/bin/bash

HOST_DIR=$1
BOARD_DIR=$2
IMAGES_DIR=$3

# Download U-Boot mainline
"${BR2_EXTERNAL_REGLINUX_PATH}/board/scripts/fetch-uboot-tarball.sh" "2025.01" "u-boot-2025.01.tar.bz2"
tar xf u-boot-2025.01.tar.bz2
cd u-boot-2025.01

# Apply patches
"${BR2_EXTERNAL_REGLINUX_PATH}/board/scripts/uboot-apply-patches.sh" "${PWD}" \
	"${BR2_EXTERNAL_REGLINUX_PATH}/board/reglinux/uboot_patches/meson64-common" || exit 1

# Make config
make khadas-vim3l_defconfig
# boot at once (a key already held still stops it)
./scripts/config --set-val BOOTDELAY 0
make olddefconfig

# Build it
ARCH=aarch64 CROSS_COMPILE="${HOST_DIR}/bin/aarch64-buildroot-linux-gnu-" make -j$(nproc)
mkdir -p ../../uboot-vim3l

# Copy u-boot.bin as u-boot.raw for chainloading
cp u-boot.bin ../../uboot-vim3l/u-boot.raw

# Clone LibreElec Amlogic FIP
git clone --depth 1 https://github.com/LibreELEC/amlogic-boot-fip

# Build with FIP package and put to appropriate place
cd amlogic-boot-fip && ./build-fip.sh khadas-vim3l ../u-boot.bin ../../../uboot-vim3l/
