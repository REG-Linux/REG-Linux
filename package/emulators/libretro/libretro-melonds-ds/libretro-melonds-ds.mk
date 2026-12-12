################################################################################
#
# libretro-melonds-ds
#
################################################################################

LIBRETRO_MELONDS_DS_VERSION = v1.4.0
LIBRETRO_MELONDS_DS_SITE = https://github.com/JesseTG/melonds-ds.git
LIBRETRO_MELONDS_DS_SITE_METHOD = git
LIBRETRO_MELONDS_DS_LICENSE = GPLv2
LIBRETRO_MELONDS_DS_DEPENDENCIES = libpcap

LIBRETRO_MELONDS_DS_SUPPORTS_IN_SOURCE_BUILD = NO

LIBRETRO_MELONDS_DS_CONF_OPTS += -DCMAKE_BUILD_TYPE=Release
LIBRETRO_MELONDS_DS_CONF_OPTS += -DBUILD_SHARED_LIBS=OFF
# melonDS DS fetches its melonDS core at configure time from a moving branch
# (JesseTG/melonDS jtg/fix-uninitialized-opengl): pin the commit, the one
# checked for 16K pages, so builds are reproducible.
LIBRETRO_MELONDS_DS_CONF_OPTS += -DMELONDS_REPOSITORY_TAG=16f127dbb587a73371827ce79689c5d237c4b59b
#LIBRETRO_MELONDS_DS_CONF_OPTS += -DBUILD_QT_SDL=OFF

# OpenGL backend — must match RetroArch's API selection.
# Key off HAS_DESKTOP_OPENGL rather than HAS_LIBGL (polluted by XWayland).
ifeq ($(BR2_PACKAGE_HAS_DESKTOP_OPENGL),y)
LIBRETRO_MELONDS_DS_DEPENDENCIES += libgl
endif

ifeq ($(BR2_PACKAGE_HAS_LIBGLES),y)
LIBRETRO_MELONDS_DS_DEPENDENCIES += libgles
endif

define LIBRETRO_MELONDS_DS_INSTALL_TARGET_CMDS
	$(INSTALL) -D $(@D)/buildroot-build/src/libretro/melondsds_libretro.so \
		$(TARGET_DIR)/usr/lib/libretro/melondsds_libretro.so
	mkdir -p $(TARGET_DIR)/usr/share/libretro/info
	cp $(@D)/buildroot-build/melondsds_libretro.info \
	    $(TARGET_DIR)/usr/share/libretro/info/melondsds_libretro.info
endef

$(eval $(cmake-package))
