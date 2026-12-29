################################################################################
#
# libretro-supermodel
#
################################################################################
# Version: Commits on Dec 26, 2026
LIBRETRO_SUPERMODEL_VERSION = fc972b6e12b6d828d4227233d800106ede66178e
LIBRETRO_SUPERMODEL_SITE = $(call github,libretro,Libretro-Supermodel,$(LIBRETRO_SUPERMODEL_VERSION))
LIBRETRO_SUPERMODEL_LICENSE = GPLv3

LIBRETRO_SUPERMODEL_PLATFORM = $(LIBRETRO_PLATFORM)
LIBRETRO_SUPERMODEL_DEPENDENCIES += zlib
LIBRETRO_SUPERMODEL_TARGET_LDFLAGS = $(TARGET_LDFLAGS)

# Same GL/GLES split as RetroArch (retroarch.mk keys off HAS_DESKTOP_OPENGL):
# a GLES3 core in a desktop-GL RetroArch fails with "Requesting OpenGLES3
# context, but RetroArch is compiled against OpenGL".
ifeq ($(BR2_PACKAGE_HAS_DESKTOP_OPENGL),y)
LIBRETRO_SUPERMODEL_DEPENDENCIES += libgl libglu
# platform=unix adds the host's -I/usr/include unless CROSS_COMPILE is set
# (passed in the build command).
LIBRETRO_SUPERMODEL_PLATFORM = unix
else ifeq ($(BR2_PACKAGE_HAS_LIBGLES),y)
# GLES3/New3D renderer (no GLU needed)
LIBRETRO_SUPERMODEL_DEPENDENCIES += libgles
ifeq ($(BR2_aarch64),y)
LIBRETRO_SUPERMODEL_PLATFORM = aarch64
else
# platform=aarch64 selects the 64-bit JIT whatever the compiler targets
LIBRETRO_SUPERMODEL_PLATFORM = unix
LIBRETRO_SUPERMODEL_MAKE_OPTS += GLES=1
endif
endif

define LIBRETRO_SUPERMODEL_BUILD_CMDS
	$(TARGET_CONFIGURE_OPTS) \
	    LDFLAGS="$(LIBRETRO_SUPERMODEL_TARGET_LDFLAGS)" \
	    $(MAKE) CXX="$(TARGET_CXX)" CC="$(TARGET_CC)" \
	    LD="$(TARGET_CXX)" -C $(@D) -f Makefile \
	    platform="$(LIBRETRO_SUPERMODEL_PLATFORM)" \
	    CROSS_COMPILE="$(TARGET_CROSS)" \
	    $(LIBRETRO_SUPERMODEL_MAKE_OPTS) \
	    GIT_VERSION="-$(shell echo $(LIBRETRO_SUPERMODEL_VERSION) | cut -c 1-7)"
endef

define LIBRETRO_SUPERMODEL_INSTALL_TARGET_CMDS
	$(INSTALL) -D $(@D)/supermodel_libretro.so \
		$(TARGET_DIR)/usr/lib/libretro/supermodel_libretro.so
	$(INSTALL) -D $(@D)/supermodel_libretro.info \
		$(TARGET_DIR)/usr/share/libretro/info/supermodel_libretro.info
endef

$(eval $(generic-package))
