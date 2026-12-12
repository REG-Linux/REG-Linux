#!/bin/bash

HOST_DIR=$1
BOARD_DIR=$2
IMAGES_DIR=$3

# Download U-Boot mainline
"${BR2_EXTERNAL_REGLINUX_PATH}/board/scripts/fetch-uboot-tarball.sh" "2025.01" "u-boot-2025.01.tar.bz2"
tar xf u-boot-2025.01.tar.bz2
cd u-boot-2025.01

# Apply patches
PATCHES="${BOARD_DIR}/patches/uboot/*.patch"
for patch in $PATCHES
do
echo "Applying patch: $patch"
patch -p1 < $patch
done

# Make config
make bananapi-m5_defconfig
# boot at once (a key already held still stops it)
./scripts/config --set-val BOOTDELAY 0
make olddefconfig

# Build it
ARCH=aarch64 CROSS_COMPILE="${HOST_DIR}/bin/aarch64-buildroot-linux-gnu-" make -j$(nproc)
mkdir -p ../../uboot-bananapi-m5

# Clone LibreElec Amlogic FIP
git clone --depth 1 https://github.com/LibreELEC/amlogic-boot-fip

# Build and put to appropriate place
cd amlogic-boot-fip && ./build-fip.sh bananapi-m5 ../u-boot.bin ../../../uboot-bananapi-m5/

