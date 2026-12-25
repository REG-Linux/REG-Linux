################################################################################
#
# sonic2013
#
################################################################################
# Version: Release on Nov 2, 2025
SONIC2013_VERSION = 1.3.3
SONIC2013_SITE = https://github.com/RSDKModding/RSDKv4-Decompilation.git
SONIC2013_SITE_METHOD = git
SONIC2013_GIT_SUBMODULES = YES
SONIC2013_LICENSE = Custom

SONIC2013_DEPENDENCIES = sdl2 libogg libvorbis
SONIC2013_CONF_OPTS += -DCMAKE_BUILD_TYPE=Release
SONIC2013_CONF_OPTS += -DBUILD_SHARED_LIBS=OFF
SONIC2013_CONF_OPTS += -DBUILD_STATIC_LIBS=ON
SONIC2013_CONF_OPTS += -DGAME_INCLUDE_EDITOR=OFF
SONIC2013_CONF_OPTS += -DRETRO_OUTPUT_NAME=sonic2013
SONIC2013_CONF_OPTS += -DRETRO_SUBSYSTEM=SDL2
# required by the licence for any binary given to others: Origins Plus content off
SONIC2013_CONF_OPTS += -DRETRO_DISABLE_PLUS=ON

ifeq ($(BR2_PACKAGE_HAS_LIBGL),y)
    SONIC2013_DEPENDENCIES += libglew libglu
endif

define SONIC2013_BUILD_CMDS
	$(TARGET_CONFIGURE_OPTS) $(MAKE) -C $(@D) -f Makefile VERBOSE=1
endef

define SONIC2013_INSTALL_TARGET_CMDS
	$(TARGET_STRIP) $(@D)/sonic2013
	$(INSTALL) -D -m 0755 $(@D)/sonic2013 $(TARGET_DIR)/usr/bin/sonic2013
endef

$(eval $(cmake-package))
