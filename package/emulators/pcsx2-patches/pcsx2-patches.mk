################################################################################
#
# pcsx2-patches
#
################################################################################

# Upstream only publishes a rolling "latest" release, fetched at every build.
# Kept apart from pcsx2, so its patches are always current.
PCSX2_PATCHES_SOURCE =

define PCSX2_PATCHES_INSTALL_TARGET_CMDS
	mkdir -p $(TARGET_DIR)/usr/share/reglinux/datainit/bios/ps2
	curl -L \
		https://github.com/PCSX2/pcsx2_patches/releases/download/latest/patches.zip -o \
		$(TARGET_DIR)/usr/share/reglinux/datainit/bios/ps2/patches.zip
endef

$(eval $(generic-package))
