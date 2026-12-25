################################################################################
#
# retroachievements-sounds
#
################################################################################

# where each sound comes from: README.md
RETROACHIEVEMENTS_SOUNDS_LICENSE = CC0-1.0
RETROACHIEVEMENTS_SOUNDS_LICENSE_FILES = LICENSE README.md

define RETROACHIEVEMENTS_SOUNDS_EXTRACT_CMDS
	cp $(RETROACHIEVEMENTS_SOUNDS_PKGDIR)/LICENSE $(RETROACHIEVEMENTS_SOUNDS_PKGDIR)/README.md $(@D)/
endef

define RETROACHIEVEMENTS_SOUNDS_INSTALL_TARGET_CMDS
	mkdir -p $(TARGET_DIR)/usr/share/libretro/assets/sounds/
	cp -r $(RETROACHIEVEMENTS_SOUNDS_PKGDIR)/sounds/*.ogg $(TARGET_DIR)/usr/share/libretro/assets/sounds/
endef

$(eval $(generic-package))
