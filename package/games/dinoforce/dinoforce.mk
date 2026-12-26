################################################################################
#
# dinoforce
#
################################################################################
# Version: ROM file published on Nov 25, 2022
DINOFORCE_VERSION = 20221125
DINOFORCE_SITE = https://dinoforce.pceworks.net
DINOFORCE_SOURCE = Dinoforce_PCEngine.zip
DINOFORCE_LICENSE = PROPRIETARY (included by permission of PCEWorks)
DINOFORCE_LICENSE_FILES = Dinoforce-license.txt
# PCEWorks asks that the ROM not be hosted anywhere else
DINOFORCE_REDISTRIBUTE = NO

define DINOFORCE_EXTRACT_CMDS
	$(UNZIP) -o $(DINOFORCE_DL_DIR)/$(DINOFORCE_SOURCE) -d $(@D)
	cp $(DINOFORCE_PKGDIR)/pcengine/Dinoforce-license.txt $(@D)/
endef

define DINOFORCE_INSTALL_TARGET_CMDS
	mkdir -p $(TARGET_DIR)/usr/share/reglinux/datainit/roms/pcengine
	cp -pr $(DINOFORCE_PKGDIR)/pcengine/. \
		$(TARGET_DIR)/usr/share/reglinux/datainit/roms/pcengine/
	$(INSTALL) -m 0644 "$(@D)/Dinoforce (J).pce" \
		$(TARGET_DIR)/usr/share/reglinux/datainit/roms/pcengine/Dinoforce.pce
endef

define DINOFORCE_PRUNE_VIDEOS
	rm -rf $(TARGET_DIR)/usr/share/reglinux/datainit/roms/pcengine/videos
endef

# Do NOT bundle if neither ffmpeg variant is built
ifeq ($(BR2_PACKAGE_FFMPEG)$(BR2_PACKAGE_RS_FFMPEG),)
DINOFORCE_POST_INSTALL_TARGET_HOOKS += DINOFORCE_PRUNE_VIDEOS
endif

$(eval $(generic-package))
