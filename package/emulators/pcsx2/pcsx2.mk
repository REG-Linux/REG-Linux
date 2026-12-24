################################################################################
#
# PCSX2
#
################################################################################
PCSX2_VERSION = v2.8.2
PCSX2_SITE = https://github.com/pcsx2/pcsx2.git
PCSX2_SITE_METHOD = git
PCSX2_GIT_SUBMODULES = YES
PCSX2_LICENSE = GPLv3
PCSX2_LICENSE_FILE = COPYING.GPLv3

PCSX2_SUPPORTS_IN_SOURCE_BUILD = NO

PCSX2_DEPENDENCIES += xorgproto alsa-lib freetype zlib libpng shaderc ecm
PCSX2_DEPENDENCIES += libaio portaudio libsoundtouch sdl3 libpcap yaml-cpp
PCSX2_DEPENDENCIES += libsamplerate fmt reglinux-qt6 libcurl kddockwidgets
PCSX2_DEPENDENCIES += libbacktrace jpeg webp plutosvg rapidyaml host-clang
PCSX2_DEPENDENCIES += xlib_libXi
# 003-lightguns.patch links libudev directly.
PCSX2_DEPENDENCIES += udev
# host-clang does not bring lld, which the link flags below need.
PCSX2_DEPENDENCIES += host-lld

PCSX2_CONF_OPTS += -DCMAKE_C_COMPILER=$(HOST_DIR)/bin/clang
PCSX2_CONF_OPTS += -DCMAKE_CXX_COMPILER=$(HOST_DIR)/bin/clang++
PCSX2_CONF_OPTS += -DCMAKE_LINKER=$(HOST_DIR)/bin/lld
PCSX2_CONF_OPTS += -DCMAKE_EXE_LINKER_FLAGS="-fuse-ld=lld -lm -lstdc++"
PCSX2_CONF_OPTS += -DCMAKE_SHARED_LINKER_FLAGS="-fuse-ld=lld"
PCSX2_CONF_OPTS += -DCMAKE_MODULE_LINKER_FLAGS="-fuse-ld=lld"
PCSX2_CONF_OPTS += -DCMAKE_BUILD_TYPE=Release
PCSX2_CONF_OPTS += -DBUILD_SHARED_LIBS=OFF
PCSX2_CONF_OPTS += -DENABLE_TESTS=OFF
PCSX2_CONF_OPTS += -DUSE_SYSTEM_LIBS=AUTO
# The following flag is misleading and *needed* ON to avoid doing -march=native
PCSX2_CONF_OPTS += -DDISABLE_ADVANCE_SIMD=ON
# Enable IPO/LTO on PCSX2 core as we are now fully Clang-based
PCSX2_CONF_OPTS += -DLTO_PCSX2_CORE=ON

# Since v2.3.168 Wayland is ON by default, should disable X11 but does not build yet
PCSX2_CONF_OPTS += -DWAYLAND_API=ON
PCSX2_CONF_OPTS += -DX11_API=ON

ifeq ($(BR2_PACKAGE_HAS_LIBGL),y)
    PCSX2_CONF_OPTS += -DUSE_OPENGL=ON
    PCSX2_DEPENDENCIES += libgl
else
    PCSX2_CONF_OPTS += -DUSE_OPENGL=OFF
endif

ifeq ($(BR2_PACKAGE_REGLINUX_VULKAN),y)
    PCSX2_CONF_OPTS += -DUSE_VULKAN=ON
    PCSX2_DEPENDENCIES += vulkan-headers
else
    PCSX2_CONF_OPTS += -DUSE_VULKAN=OFF
endif

define PCSX2_INSTALL_TARGET_CMDS
	$(INSTALL) -m 0755 -D $(@D)/buildroot-build/bin/pcsx2-qt \
        $(TARGET_DIR)/usr/pcsx2/bin/pcsx2-qt
	mkdir -p $(TARGET_DIR)/usr/bin
	ln -sf /usr/pcsx2/bin/pcsx2-qt $(TARGET_DIR)/usr/bin/pcsx2-qt
	cp -pr  $(@D)/bin/resources $(TARGET_DIR)/usr/pcsx2/bin/
    cp -pr  $(@D)/buildroot-build/bin/translations $(TARGET_DIR)/usr/pcsx2/bin/
    # use our SDL config
    rm $(TARGET_DIR)/usr/pcsx2/bin/resources/game_controller_db.txt
endef

define PCSX2_TEXTURES
	mkdir -p $(TARGET_DIR)/usr/pcsx2/bin/resources/textures
	cp -pr $(BR2_EXTERNAL_REGLINUX_PATH)/package/emulators/pcsx2/textures/ \
        $(TARGET_DIR)/usr/pcsx2/bin/resources/
endef

# patches.zip comes from the pcsx2-patches package.

PCSX2_POST_INSTALL_TARGET_HOOKS += PCSX2_TEXTURES

define PCSX2_CROSSHAIRS
	mkdir -p $(TARGET_DIR)/usr/pcsx2/bin/resources/crosshairs
	cp -pr $(BR2_EXTERNAL_REGLINUX_PATH)/package/emulators/pcsx2/crosshairs/ \
        $(TARGET_DIR)/usr/pcsx2/bin/resources/
endef

PCSX2_POST_INSTALL_TARGET_HOOKS += PCSX2_CROSSHAIRS

$(eval $(cmake-package))
