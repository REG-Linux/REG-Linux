################################################################################
#
# libretro-vice
#
################################################################################
# Version: Commits on Dec 14, 2026
LIBRETRO_VICE_VERSION = cd72607de795d70fee50b77b8ada053c7847ef55
LIBRETRO_VICE_SITE = $(call github,libretro,vice-libretro,$(LIBRETRO_VICE_VERSION))
LIBRETRO_VICE_LICENSE = GPLv2

LIBRETRO_VICE_PLATFORM = $(LIBRETRO_PLATFORM)

ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_BCM2835),y)
LIBRETRO_VICE_PLATFORM = rpi1
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_BCM2836),y)
LIBRETRO_VICE_PLATFORM = rpi2
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_BCM2837),y)
LIBRETRO_VICE_PLATFORM = rpi3_64
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_BCM2711),y)
LIBRETRO_VICE_PLATFORM = rpi4
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_BCM2712),y)
LIBRETRO_VICE_PLATFORM = rpi5
else ifeq ($(BR2_cortex_a7),y)
LIBRETRO_VICE_PLATFORM = classic_armv7_a7
else ifeq ($(BR2_arm),y)
LIBRETRO_VICE_PLATFORM = armv neon
else ifeq ($(BR2_aarch64),y)
LIBRETRO_VICE_PLATFORM = unix
endif

# strcasestr() is a GNU extension: musl only declares it with _GNU_SOURCE,
# and GCC 14 makes the implicit declaration an error (libretro-core.c). The
# Makefile appends to CFLAGS, so pass it through the environment.
LIBRETRO_VICE_MAKE_ENV = $(TARGET_CONFIGURE_OPTS) CFLAGS="$(TARGET_CFLAGS) -D_GNU_SOURCE"

# One build per enabled machine (objectclean between them): the
# LIBRETRO_VICE_X* options choose which cores are built and installed.
LIBRETRO_VICE_EMUTYPES = \
	$(if $(BR2_PACKAGE_LIBRETRO_VICE_X64),x64) \
	$(if $(BR2_PACKAGE_LIBRETRO_VICE_X128),x128) \
	$(if $(BR2_PACKAGE_LIBRETRO_VICE_XPET),xpet) \
	$(if $(BR2_PACKAGE_LIBRETRO_VICE_XPLUS4),xplus4) \
	$(if $(BR2_PACKAGE_LIBRETRO_VICE_XVIC),xvic) \
	$(if $(BR2_PACKAGE_LIBRETRO_VICE_X64SC),x64sc) \
	$(if $(BR2_PACKAGE_LIBRETRO_VICE_XSCPU64),xscpu64) \
	$(if $(BR2_PACKAGE_LIBRETRO_VICE_X64DTV),x64dtv)

define LIBRETRO_VICE_BUILD_CMDS
	$(LIBRETRO_VICE_MAKE_ENV) $(MAKE) -C $(@D) -f Makefile clean
	$(foreach t,$(LIBRETRO_VICE_EMUTYPES),
	$(LIBRETRO_VICE_MAKE_ENV) $(MAKE) CXX="$(TARGET_CXX)" CC="$(TARGET_CC)" \
	    -C $(@D) -f Makefile platform="$(LIBRETRO_VICE_PLATFORM)" EMUTYPE=$(t)
	$(LIBRETRO_VICE_MAKE_ENV) $(MAKE) -C $(@D) -f Makefile objectclean
	)
endef

define LIBRETRO_VICE_INSTALL_TARGET_CMDS
	$(foreach t,$(LIBRETRO_VICE_EMUTYPES),
	$(INSTALL) -D $(@D)/vice_$(t)_libretro.so $(TARGET_DIR)/usr/lib/libretro/vice_$(t)_libretro.so
	)
endef

$(eval $(generic-package))
