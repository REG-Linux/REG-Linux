#!/bin/bash -e

# PWD = source dir
# BASE_DIR = build dir
# BUILD_DIR = base dir/build
# HOST_DIR = base dir/host
# BINARIES_DIR = images dir
# TARGET_DIR = target dir

# Package modules
source "${BR2_EXTERNAL_REGLINUX_PATH}/board/reglinux/scripts/package-kernel-modules.sh"

# Package firmware
source "${BR2_EXTERNAL_REGLINUX_PATH}/board/reglinux/scripts/package-firmware.sh"

# the board symbol only, not the family ones (_ANY, _GLES*), as post-image-script.sh
SYSTEM_TARGET=$(grep -E "^BR2_PACKAGE_SYSTEM_TARGET_[A-Z_0-9]*=y$" "${BR2_CONFIG}" | grep -vE "_ANY=" | grep -vE "_GLES[0-9]*=" | sed -e s+'^BR2_PACKAGE_SYSTEM_TARGET_\([A-Z_0-9]*\)=y$'+'\1'+)

# Which libretro cores may run inside REG-Station (Libra): one class per core,
# from its package's licence; regmsgd sends gpl and unlisted cores to RetroArch.
# An unknown or missing licence fails the build.
python3 "${BR2_EXTERNAL_REGLINUX_PATH}/board/scripts/core-licences.py" build \
    "${BUILD_DIR}/reglinux-package-licences.txt" "${BUILD_DIR}/packages-file-list.txt" "${TARGET_DIR}" || exit 1

# /usr/share/licenses/README: every installed package and its licence; the
# texts themselves come with each package's install (external.mk)
python3 "${BR2_EXTERNAL_REGLINUX_PATH}/board/scripts/install-licences.py" \
    "${BUILD_DIR}/reglinux-package-licences.txt" "${BUILD_DIR}/packages-file-list.txt" \
    "${TARGET_DIR}" || exit 1

# For the root user:
# 1. Use Bash instead of Dash for interactive use.
# 2. Set home directory to /userdata/system instead of /root.
sed -i "s|^root:x:.*$|root:x:0:0:root:/userdata/system:/bin/bash|g" "${TARGET_DIR}/etc/passwd" || exit 1

# What was this cheats/custom for? Inherited from Batocera...
# mkdir -p "${TARGET_DIR}/usr/share/reglinux/datainit/cheats" || exit 1
# ln -sf "/userdata/cheats" "${TARGET_DIR}/usr/share/reglinux/datainit/cheats/custom" || exit 1

# we have custom urandom scripts
rm -f "${TARGET_DIR}/etc/init.d/S20urandom" || exit 1

# use /userdata/system/iptables.conf for S35iptables
rm -f "${TARGET_DIR}/etc/iptables.conf" || exit 1
ln -sf "/userdata/system/iptables.conf" "${TARGET_DIR}/etc/iptables.conf" || exit 1

# acpid requires /var/run, so, requires S03populate
if test -e "${TARGET_DIR}/etc/init.d/S02acpid"
then
    mv "${TARGET_DIR}/etc/init.d/S02acpid" "${TARGET_DIR}/etc/init.d/S05acpid" || exit 1
fi

# we don't want default xorg files
rm -f "${TARGET_DIR}/etc/X11/xorg.conf"  || exit 1
rm -f "${TARGET_DIR}/etc/init.d/S40xorg" || exit 1

# remove the S40bluetoothd
rm -f "${TARGET_DIR}/etc/init.d/S40bluetoothd" || exit 1

# drop Vulkan registry data (build-time only)
rm -rf "${TARGET_DIR}/usr/share/vulkan/registry" || exit 1

# drop MAME history data (UI metadata only)
rm -rf "${TARGET_DIR}/usr/bin/mame/history" || exit 1

# drop Mesa OpenCL/CLSPV bitcode (OpenCL not enabled in this build)
rm -rf "${TARGET_DIR}/usr/share/clc" || exit 1

# we want an empty boot directory (grub installation copy some files in the target boot directory)
rm -rf "${TARGET_DIR}/boot/grub" || exit 1

# Python stdlib parts nothing runs on the device:
# - turtledemo, __phello__ (frozen-module demo)
#   venv and ensurepip (with its bundled pip wheel, 1.9 MB) stay: users and
#   PortMaster create venvs under /userdata to pip-install what REG lacks
# - test units of site-packages
# - libtalloc's Python binding: built whenever python3 is on, nothing uses it
#   (and it was named for the build host, x86_64, on ARM images)
for pydir in "${TARGET_DIR}"/usr/lib/python3.*; do
    [ -d "${pydir}" ] || continue
    for mod in turtledemo __phello__; do
        rm -rf "${pydir:?}/${mod}"
    done
    [ -d "${pydir}/site-packages" ] && \
        find "${pydir}/site-packages" -depth -type d -name tests -exec rm -rf {} +
    rm -f "${pydir}"/site-packages/talloc.cpython-*.so
    # Only .py files are shipped (BR2_PACKAGE_PYTHON3_PY_ONLY). The root is a
    # squashfs under a RAM overlay, so __pycache__ next to the sources would
    # fill RAM: compile into /userdata instead, kept across reboots. Python
    # creates the directories; if /userdata is not writable it just skips
    # writing. Only where the stdlib is installed: some packages leave an
    # empty python3.x directory on boards without python3.
    [ -e "${pydir}/os.py" ] || continue
    cat > "${pydir}/sitecustomize.py" <<'PYEOF'
import sys
sys.pycache_prefix = "/userdata/system/.cache/python"
PYEOF
done

# dbus - run early for network (iwd prerequisite) and pipewire
if test -e "${TARGET_DIR}/etc/init.d/S30dbus-daemon"
then
    mv "${TARGET_DIR}/etc/init.d/S30dbus-daemon"    "${TARGET_DIR}/etc/init.d/S01dbus-daemon"    || exit 1
fi

# network - move to make ifaces up sooner, mainly mountable/unmountable before/after share
if test -e "${TARGET_DIR}/etc/init.d/S40network"
then
    mv "${TARGET_DIR}/etc/init.d/S40network" "${TARGET_DIR}/etc/init.d/S07network" || exit 1
fi

# rngd
if test -e "${TARGET_DIR}/etc/init.d/S21rngd"
then
    mv "${TARGET_DIR}/etc/init.d/S21rngd"    "${TARGET_DIR}/etc/init.d/S33rngd"    || exit 1 # move because it takes several seconds (on odroidgoa for example)
    sed -i "s/start-stop-daemon -S -q /start-stop-daemon -S -q -N 10 /g" "${TARGET_DIR}/etc/init.d/S33rngd"  || exit 1 # set rngd niceness to 10 (to decrease slowdown of other processes)
fi

# kill diagtool and the libclang libraries in target: Mesa selects target
# clang on some targets, but only uses it at build time. Any LLVM version;
# kept if something in the target references them (e.g. Mesa rusticl).
if test -e "${TARGET_DIR}/usr/bin/diagtool"
then
    rm "${TARGET_DIR}/usr/bin/diagtool" || exit 1
fi
CLANG_LIBS="$(find "${TARGET_DIR}/usr/lib" -maxdepth 1 -name 'libclang*.so*' \( -type f -o -type l \))"
if test -n "${CLANG_LIBS}"
then
    CLANG_USERS="$(grep -rlF --exclude='libclang*.so*' 'libclang' "${TARGET_DIR}/usr/lib" "${TARGET_DIR}/usr/bin" 2>/dev/null | grep -E '\.so|/bin/' | head -5)"
    if test -z "${CLANG_USERS}"
    then
        echo "${CLANG_LIBS}" | while read -r f; do rm -f "${f:?}" || exit 1; done || exit 1
        echo "post-build: removed unused $(echo "${CLANG_LIBS}" | wc -l) libclang files"
    else
        echo "post-build: libclang kept, referenced by: ${CLANG_USERS}"
    fi
fi

# tmpfs or sysfs is mounted over theses directories
# clear these directories is required for the upgrade (otherwise, tar xf fails)
rm -rf "${TARGET_DIR}/"{var,run,sys,tmp} || exit 1
mkdir "${TARGET_DIR}/"{var,run,sys,tmp}  || exit 1

# make /etc/shadow a file generated from /boot/system-boot.conf for security
rm -f "${TARGET_DIR}/etc/shadow" || exit 1
touch "${TARGET_DIR}/run/reglinux.shadow"
(cd "${TARGET_DIR}/etc" && ln -sf "../run/reglinux.shadow" "shadow") || exit 1

# fix pixbuf : Unable to load image-loading module: /lib/gdk-pixbuf-2.0/2.10.0/loaders/libpixbufloader-png.so
# this fix is to be removed once fixed. i've not found the exact source in buildroot. it prevents to display icons in filemanager and some others
if test "${SYSTEM_TARGET}" = "X86" -o "${SYSTEM_TARGET}" = X86_64
then
    ln -sf "/usr/lib/gdk-pixbuf-2.0" "${TARGET_DIR}/lib/gdk-pixbuf-2.0" || exit 1
fi

# timezone
# file generated from the output directory and compared to https://en.wikipedia.org/wiki/List_of_tz_database_time_zones
# because i don't know how to list correctly them
(cd "${TARGET_DIR}/usr/share/zoneinfo" && find -L . -type f | grep -vE '/right/|/posix/|\.tab|Factory' | sed -e s+'^\./'++ | sort) > "${TARGET_DIR}/usr/share/reglinux/tz"

# alsa lib
# on x86_64, pcsx2 has no sound because getgrnam_r returns successfully but the result parameter is not filled for an unknown reason (in alsa-lib)
AUDIOGROUP=$(grep -E "^audio:" "${TARGET_DIR}/etc/group" | cut -d : -f 3)
sed -i -e s+'defaults.pcm.ipc_gid .*$'+'defaults.pcm.ipc_gid '"${AUDIOGROUP}"+ "${TARGET_DIR}/usr/share/alsa/alsa.conf" || exit 1

# bios file
mkdir -p "${TARGET_DIR}/usr/share/reglinux/datainit/bios" || exit 1
REGLINUX_BIOS_MANIFEST="${BR2_EXTERNAL_REGLINUX_PATH}/package/system/reglinux-systems/bios-manifest.json" \
    python "${BR2_EXTERNAL_REGLINUX_PATH}/package/system/reglinux-scripts/scripts/system-systems" --createReadme > "${TARGET_DIR}/usr/share/reglinux/datainit/bios/readme.txt" || exit 1

# enable serial console
SYSTEM_GETTY_PORT=$(grep "BR2_TARGET_GENERIC_GETTY_PORT" "${BR2_CONFIG}" | sed 's/.*\"\(.*\)\"/\1/')
if [[ -n "${SYSTEM_GETTY_PORT}" ]]; then
    SYSTEM_GETTY_BAUDRATE=$(grep -E "^BR2_TARGET_GENERIC_GETTY_BAUDRATE_[0-9]*=y$" "${BR2_CONFIG}" | sed -e s+'^BR2_TARGET_GENERIC_GETTY_BAUDRATE_\([0-9]*\)=y$'+'\1'+)
    sed -i -e '/# GENERIC_SERIAL$/s~^.*#~S0::respawn:/sbin/getty -n -L -l /usr/bin/system-autologin '${SYSTEM_GETTY_PORT}' '${SYSTEM_GETTY_BAUDRATE}' vt100 #~' \
        ${TARGET_DIR}/etc/inittab
fi

# make sure /etc/init.d scripts are executable
chmod 755 "${TARGET_DIR}/etc/init.d"/S*

# compress SHARE initialization files (/usr/share/reglinux/datainit)
# The image and its manifest ship on the FAT boot partition as boot/boot/datainit
# and boot/boot/datainit.list, so they go to BINARIES_DIR next to modules/firmware
# rather than into the rootfs.
( cd "${TARGET_DIR}/usr/share/reglinux/datainit" || exit 1
find -mindepth 1 -maxdepth 1 -type d -printf "%p/\n" 2>/dev/null
find roms/ -mindepth 1 -maxdepth 1 -type d -printf "%p/\n" 2>/dev/null
find system/ -mindepth 1 -maxdepth 1 -type d -printf "%p/\n" 2>/dev/null
find roms/mame/mame2003/ \( -type f -o -xtype l \) 2>/dev/null
find system/ \( -type f -o -xtype l \) -mindepth 1 -maxdepth 1 2>/dev/null
) | sed 's|^\./||g' | sort -u >"${BINARIES_DIR}/datainit.list"

# TARGET_DIR persists across incremental builds and is rsynced verbatim into the
# rootfs, so drop any copy left over from a build that predates the move.
rm -f "${TARGET_DIR}/usr/share/reglinux/datainit.squashfs" \
      "${TARGET_DIR}/usr/share/reglinux/datainit.list"

# x86: xz with 1 MiB blocks keeps the image under GitHub's 2 GiB release file
# limit (3.9 MB smaller than zstd on x86_64_v3). The data is mostly already
# compressed, so other boards keep zstd and its faster first-boot extraction.
DATAINIT_COMP="-comp zstd"
case "${SYSTEM_TARGET}" in
    X86_64|X86_64_V3) DATAINIT_COMP="-comp xz -b 1M" ;;
esac
rm -f "${BINARIES_DIR}/datainit"
"${HOST_DIR}/bin/mksquashfs" "${TARGET_DIR}/usr/share/reglinux/datainit" "${BINARIES_DIR}/datainit" ${DATAINIT_COMP} -all-root -no-recovery || exit 1
