################################################################################
#
# reglinux-scummvm
#
################################################################################
# Version: the tag REG-ScummVM releases under. The build workflow takes it from
# scummvm.mk's SCUMMVM_VERSION, so the two must agree.
REGLINUX_SCUMMVM_VERSION = v2026.4.0
# Release ASSET, not the github() helper - that one resolves to /archive/ and
# would fetch a repo snapshot instead of the prebuilt tarball.
REGLINUX_SCUMMVM_SITE = https://github.com/REG-Linux/REG-ScummVM/releases/download/$(REGLINUX_SCUMMVM_VERSION)
REGLINUX_SCUMMVM_LICENSE = GPLv2

# The prebuilt is chosen by CPU flavour, not by board: boards sharing a flavour
# share a bundle. Flavours, fallbacks and builder boards are in
# package/system/prebuilt-cpus.txt and prebuilt-builders.txt.
REGLINUX_SCUMMVM_CPU = $(call reglinux-prebuilt-cpu,scummvm)

# Compute the archive source file name
REGLINUX_SCUMMVM_SOURCE = reglinux-scummvm-$(REGLINUX_SCUMMVM_VERSION)-$(REGLINUX_SCUMMVM_CPU).tar.xz

# This is a rootfs overlay rooted at target/, not a source tree, so skip the
# extract step and untar straight into TARGET_DIR at install time. Buildroot
# still downloads it to $(REGLINUX_SCUMMVM_DL_DIR), so it is cached across builds.
REGLINUX_SCUMMVM_EXTRACT_CMDS =

REGLINUX_SCUMMVM_PRE_DOWNLOAD_HOOKS += REGLINUX_PREBUILT_REQUIRE

define REGLINUX_SCUMMVM_INSTALL_TARGET_CMDS
	$(call REGLINUX_PREBUILT_ABI_CHECK,$(REGLINUX_SCUMMVM_DL_DIR)/$(REGLINUX_SCUMMVM_SOURCE))
	# copy the prebuilt stuff to rootfs (members are rooted at target/)
	tar -xJf $(REGLINUX_SCUMMVM_DL_DIR)/$(REGLINUX_SCUMMVM_SOURCE) -C $(TARGET_DIR)/../ \
		--exclude=prebuilt.abi
endef

$(eval $(generic-package))
