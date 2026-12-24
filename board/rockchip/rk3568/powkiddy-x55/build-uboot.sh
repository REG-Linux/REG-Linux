#!/bin/bash

HOST_DIR=$1
BOARD_DIR=$2
IMAGES_DIR=$3

# Define U-Boot version we use
# RC tarballs are not on ftp.denx.de, only as tag archives on source.denx.de
# (they unpack as u-boot-v<version>/). Back to the ftp URL for a final release.
UBOOT_VERSION=2026.10-rc5

# Define rkbin commit we use
RKBIN_COMMIT=7c35e21a8529b3758d1f051d1a5dc62aae934b2b

# Download U-Boot
wget -O u-boot-${UBOOT_VERSION}.tar.bz2 "https://source.denx.de/u-boot/u-boot/-/archive/v${UBOOT_VERSION}/u-boot-v${UBOOT_VERSION}.tar.bz2"

# Extract it
tar xf u-boot-${UBOOT_VERSION}.tar.bz2 --transform "s#^u-boot-v${UBOOT_VERSION}#u-boot-${UBOOT_VERSION}#"

# Clone rkbin, checkout our commit
git clone https://github.com/rockchip-linux/rkbin
cd rkbin
git checkout ${RKBIN_COMMIT}
cd ..

# Enter directory
cd u-boot-${UBOOT_VERSION}

# Apply patches if any
PATCHES="${BR2_EXTERNAL_REGLINUX_PATH}/board/rockchip/rk3568/patches/uboot/*.patch"
for patch in $PATCHES
do
[ -e "$patch" ] || continue
echo "Applying patch: $patch"
patch -p1 < $patch
done

# Build bootloader
export BL31=../rkbin/bin/rk35/rk3568_bl31_v1.44.elf
export ROCKCHIP_TPL=../rkbin/bin/rk35/rk3568_ddr_1056MHz_v1.23.bin
export CROSS_COMPILE="${HOST_DIR}/bin/aarch64-buildroot-linux-gnu-"
ARCH=aarch64 make powkiddy-x55-rk3566_defconfig
# boot at once (a key already held still stops it)
./scripts/config --set-val BOOTDELAY 0
ARCH=aarch64 make olddefconfig
ARCH=aarch64 make -j$(nproc)

# Copy generated files
mkdir -p "${IMAGES_DIR}/reglinux/uboot-powkiddy-x55"
cp "${IMAGES_DIR}/reglinux/build-uboot-powkiddy-x55/u-boot-${UBOOT_VERSION}/u-boot-rockchip.bin" "${IMAGES_DIR}/reglinux/uboot-powkiddy-x55/u-boot-rockchip.bin"

# TODO consider chainloading BSP u-boot to mainline boot for Android dual boot ?
#cp "${IMAGES_DIR}/reglinux/build-uboot-powkiddy-x55/u-boot-{UBOOT_VERSION}/u-boot.bin"          "${IMAGES_DIR}/reglinux/uboot-powkiddy-x55/u-boot.bin"
