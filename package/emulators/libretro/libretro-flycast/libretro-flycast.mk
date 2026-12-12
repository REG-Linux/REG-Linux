################################################################################
#
# libretro-flycast
#
################################################################################
LIBRETRO_FLYCAST_VERSION = $(FLYCAST_VERSION)
LIBRETRO_FLYCAST_SITE = https://github.com/flyinghead/flycast.git
LIBRETRO_FLYCAST_SITE_METHOD=git
LIBRETRO_FLYCAST_GIT_SUBMODULES=YES
LIBRETRO_FLYCAST_LICENSE = GPLv2

LIBRETRO_FLYCAST_PLATFORM = $(LIBRETRO_PLATFORM)

# Target kernel page size, for board/reglinux/patches/aarch64_16k/libretro-flycast/002-page-size-16k.patch
# (16K boards only; 4K boards keep upstream's behaviour)
ifneq ($(BR2_ARM64_PAGE_SIZE_16K)$(BR2_ARM64_PAGE_SIZE_64K),)
LIBRETRO_FLYCAST_CONF_OPTS += -DPAGE_SIZE=$(REGLINUX_HOST_PAGE_SIZE)
endif
LIBRETRO_FLYCAST_CONF_OPTS += -DCMAKE_BUILD_TYPE=Release
LIBRETRO_FLYCAST_CONF_OPTS += -DBUILD_SHARED_LIBS=OFF
LIBRETRO_FLYCAST_CONF_OPTS += -DLIBRETRO=ON
LIBRETRO_FLYCAST_CONF_OPTS += -DUSE_OPENMP=ON
LIBRETRO_FLYCAST_CONF_OPTS += -DBUILD_EXTERNAL=OFF

# OpenGL backend
# Must stay in sync with RetroArch's own API selection in
# package/retroarch/retroarch/retroarch.mk — libretro cores run
# in-process with RA and their hw_render_callback context_type must
# match what RA was built with. Key off HAS_DESKTOP_OPENGL rather
# than HAS_LIBGL (which is polluted by XWayland).
ifeq ($(BR2_PACKAGE_HAS_DESKTOP_OPENGL),y)
    LIBRETRO_FLYCAST_DEPENDENCIES += libgl
    LIBRETRO_FLYCAST_CONF_OPTS += -DUSE_OPENGL=ON
else ifeq ($(BR2_PACKAGE_HAS_GLES3),y)
    LIBRETRO_FLYCAST_DEPENDENCIES += libgles
    LIBRETRO_FLYCAST_CONF_OPTS += -DUSE_GLES=ON -DUSE_GLES2=OFF
else ifeq ($(BR2_PACKAGE_HAS_GLES2),y)
    LIBRETRO_FLYCAST_DEPENDENCIES += libgles
    LIBRETRO_FLYCAST_CONF_OPTS += -DUSE_GLES2=ON -DUSE_GLES=OFF
endif

# Vulkan backend
ifeq ($(BR2_PACKAGE_REGLINUX_VULKAN),y)
    LIBRETRO_FLYCAST_CONF_OPTS += -DUSE_VULKAN=ON
else
    LIBRETRO_FLYCAST_CONF_OPTS += -DUSE_VULKAN=OFF
endif

ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_RK3399),y)
    LIBRETRO_FLYCAST_CONF_OPTS += -DRK3399=ON
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_RK3568),y)
    LIBRETRO_FLYCAST_CONF_OPTS += -DRK3568=ON
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_BCM2711),y)
    LIBRETRO_FLYCAST_CONF_OPTS += -DRPI4=ON
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_BCM2712),y)
    LIBRETRO_FLYCAST_CONF_OPTS += -DRPI5=ON
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_XU4),y)
    LIBRETRO_FLYCAST_CONF_OPTS += -DODROIDXU4=ON
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_S922X),y)
    LIBRETRO_FLYCAST_CONF_OPTS += -DS922X=ON
endif

define LIBRETRO_FLYCAST_INSTALL_TARGET_CMDS
	$(INSTALL) -D $(@D)/flycast_libretro.so \
		$(TARGET_DIR)/usr/lib/libretro/flycast_libretro.so
endef

$(eval $(cmake-package))
