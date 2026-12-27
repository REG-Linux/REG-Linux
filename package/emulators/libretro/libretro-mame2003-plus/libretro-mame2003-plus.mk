################################################################################
#
# libretro-mame2003-plus
#
################################################################################
# Version: Commits on Dec 25, 2026
LIBRETRO_MAME2003_PLUS_VERSION = 1313f4acfbc68fb050362e70f64650467f23dab6
LIBRETRO_MAME2003_PLUS_SITE = $(call github,libretro,mame2003-plus-libretro,$(LIBRETRO_MAME2003_PLUS_VERSION))
LIBRETRO_MAME2003_PLUS_LICENSE = MAME

LIBRETRO_MAME2003_PLUS_PLATFORM = $(LIBRETRO_PLATFORM)

ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_BCM2835),y)
LIBRETRO_MAME2003_PLUS_PLATFORM = rpi1

else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_BCM2836),y)
LIBRETRO_MAME2003_PLUS_PLATFORM = rpi2
LIBRETRO_MAME2003_PLUS_EXTRA_ARGS = HAS_CYCLONE=1 HAS_DRZ80=1

else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_BCM2837),y)
LIBRETRO_MAME2003_PLUS_PLATFORM = rpi3_64

else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_BCM2711),y)
LIBRETRO_MAME2003_PLUS_PLATFORM = rpi4_64

else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_BCM2712),y)
LIBRETRO_MAME2003_PLUS_PLATFORM = rpi5_64

else ifeq ($(BR2_aarch64),y)
LIBRETRO_MAME2003_PLUS_PLATFORM = unix

else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_S812),y)
LIBRETRO_MAME2003_PLUS_PLATFORM = s812
LIBRETRO_MAME2003_PLUS_EXTRA_ARGS = HAS_CYCLONE=1 HAS_DRZ80=1

else ifeq ($(BR2_cortex_a7),y)
LIBRETRO_MAME2003_PLUS_PLATFORM = classic_armv7_a7
LIBRETRO_MAME2003_PLUS_EXTRA_ARGS = HAS_CYCLONE=1 HAS_DRZ80=1

# any other 32-bit ARM board builds the generic "armv*" platform, which
# compiles the DrZ80 Z80 core (GPL-2.0); the named platforms above do not
else ifeq ($(BR2_arm),y)
LIBRETRO_MAME2003_PLUS_LICENSE += , GPL-2.0 (DrZ80)
endif

define LIBRETRO_MAME2003_PLUS_BUILD_CMDS
	mkdir -p $(@D)/obj/mame/cpu/ccpu
	$(TARGET_CONFIGURE_OPTS) $(MAKE) CXX="$(TARGET_CXX)" CC="$(TARGET_CC)" -C $(@D)/ \
	    -f Makefile platform="$(LIBRETRO_MAME2003_PLUS_PLATFORM)" \
        GIT_VERSION=" $(shell echo $(LIBRETRO_MAME2003_PLUS_VERSION) | cut -c 1-7)"
        rsync -a --exclude mame2003-plus.xml $(@D)/metadata/ $(@D)/metadata-install/
endef

define LIBRETRO_MAME2003_PLUS_INSTALL_TARGET_CMDS
	$(INSTALL) -D $(@D)/mame2003_plus_libretro.so \
		$(TARGET_DIR)/usr/lib/libretro/mame078plus_libretro.so

	# Bios
	# Need to think of another way to use these files.
	# They take up a lot of space on tmpfs.
	mkdir -p $(TARGET_DIR)/usr/share/reglinux/datainit/bios/mame2003-plus/samples
	cp -r $(@D)/metadata-install/* \
		$(TARGET_DIR)/usr/share/reglinux/datainit/bios/mame2003-plus
	# regmsgd reads mame2003-plus.xml (the core only writes its own): gzipped into bios/databases.
	rm -rf $(TARGET_DIR)/usr/share/reglinux/datainit/bios/mame2003-plus/mame2003-plus.xml.gz \
		$(TARGET_DIR)/usr/share/regmsg/data/mame2003-plus
	mkdir -p $(TARGET_DIR)/usr/share/reglinux/datainit/bios/databases
	gzip -9nc $(@D)/metadata/mame2003-plus.xml \
		> $(TARGET_DIR)/usr/share/reglinux/datainit/bios/databases/mame2003-plus.xml.gz
endef

define LIBRETRO_MAME2003_PLUS_NAMCO_QUICK_FIX
	$(SED) 's|O3|O2|g' $(@D)/Makefile
	$(SED) 's|to continue|on Keyboard, or Left, Right on Joystick to continue|g' $(@D)/src/ui_text.c
endef

LIBRETRO_MAME2003_PLUS_PRE_BUILD_HOOKS += LIBRETRO_MAME2003_PLUS_NAMCO_QUICK_FIX

$(eval $(generic-package))
