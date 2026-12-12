################################################################################
#
# REGLINUX-MAME (Prebuilt MAME/GroovyMAME + libretro-mame)
#
################################################################################
# Version: GroovyMAME 0.289 Switchres sr222f / lr-mame 0289. The release tag
# is mame.mk's MAME_VERSION without "gm": one MAME release gets several
# Switchres revisions, each published under its own tag.
REGLINUX_MAME_VERSION = 0289sr222f
# Release ASSET, not the github() helper.
REGLINUX_MAME_SITE = https://github.com/REG-Linux/REG-MAME/releases/download/$(REGLINUX_MAME_VERSION)
REGLINUX_MAME_LICENSE = MAME

# The prebuilt is chosen by CPU flavour, not by board: boards sharing a flavour
# share a bundle. Flavours, fallbacks and builder boards are in
# package/system/prebuilt-cpus.txt and prebuilt-builders.txt.
REGLINUX_MAME_ARCH = $(call reglinux-prebuilt-cpu,mame)

# Compute the archive source file name
REGLINUX_MAME_SOURCE = reglinux-mame-$(REGLINUX_MAME_VERSION)-$(REGLINUX_MAME_ARCH).tar.xz

# This is a rootfs overlay rooted at target/, not a source tree, so skip the
# extract step and untar straight into TARGET_DIR at install time. Buildroot
# still downloads it to $(REGLINUX_MAME_DL_DIR), so it is cached across builds.
REGLINUX_MAME_EXTRACT_CMDS =

REGLINUX_MAME_CONF_INIT = $(TARGET_DIR)/usr/share/reglinux/datainit/system/configs/mame/

REGLINUX_MAME_PRE_DOWNLOAD_HOOKS += REGLINUX_PREBUILT_REQUIRE

define REGLINUX_MAME_INSTALL_TARGET_CMDS
	$(call REGLINUX_PREBUILT_ABI_CHECK,$(REGLINUX_MAME_DL_DIR)/$(REGLINUX_MAME_SOURCE))
	# a reinstall finds the hash symlink made below where tar wants a directory
	rm -rf $(TARGET_DIR)/usr/share/lr-mame/hash
	# copy the prebuilt stuff to rootfs (members are rooted at target/)
	tar -xJf $(REGLINUX_MAME_DL_DIR)/$(REGLINUX_MAME_SOURCE) -C $(TARGET_DIR)/../ \
		--exclude=prebuilt.abi

	# remove vgmplay.xml files, symlink hash files
	rm -Rf $(TARGET_DIR)/usr/share/lr-mame/hash
	rm $(TARGET_DIR)/usr/bin/mame/hash/vgmplay.xml
	ln -s /usr/bin/mame/hash $(TARGET_DIR)/usr/share/lr-mame/hash

	# Copy user -autoboot_command overrides
	mkdir -p $(REGLINUX_MAME_CONF_INIT)
	cp -R $(BR2_EXTERNAL_REGLINUX_PATH)/package/emulators/mame/autoload	$(REGLINUX_MAME_CONF_INIT)
endef

$(eval $(generic-package))
