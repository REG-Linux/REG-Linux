################################################################################
#
# reglinux-portmaster
#
# The PortMaster installer script and where it downloads from. PortMaster
# itself is not in the image.
#
################################################################################

REGLINUX_PORTMASTER_VERSION = 1.0
REGLINUX_PORTMASTER_SOURCE =
REGLINUX_PORTMASTER_LICENSE = GPL

# PortMaster releases. REG-Linux's fork until its REG-Linux support is merged
# upstream: upstream releases don't recognise REG-Linux, and PortMaster updates
# itself from wherever its build says (the fork's builds: the fork).
REGLINUX_PORTMASTER_RELEASE_URL = https://github.com/REG-Linux/PortMaster-GUI/releases/latest/download

# The sidecar release this image expects (glibc-<arch>.squashfs, .squashfs.md5
# and .VERSION)
REGLINUX_PORTMASTER_SIDECAR_URL = https://github.com/REG-Linux/glibc-sidecar/releases/download/$(GLIBC_SIDECAR_TAG)

define REGLINUX_PORTMASTER_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(REGLINUX_PORTMASTER_PKGDIR)/reglinux-portmaster \
		$(TARGET_DIR)/usr/bin/reglinux-portmaster
	$(INSTALL) -D -m 0755 "$(REGLINUX_PORTMASTER_PKGDIR)/Install PortMaster.sh" \
		"$(TARGET_DIR)/usr/share/reglinux/portmaster/Install PortMaster.sh"
	$(INSTALL) -D -m 0755 $(REGLINUX_PORTMASTER_PKGDIR)/S13portmaster \
		$(TARGET_DIR)/etc/init.d/S13portmaster
	mkdir -p $(TARGET_DIR)/usr/share/reglinux
	printf 'PM_RELEASE_URL="%s"\nSIDECAR_URL="%s"\n' \
		"$(REGLINUX_PORTMASTER_RELEASE_URL)" \
		"$(if $(BR2_PACKAGE_REGLINUX_GLIBC_MOUNT),$(REGLINUX_PORTMASTER_SIDECAR_URL))" \
		> $(TARGET_DIR)/usr/share/reglinux/portmaster.conf
endef

$(eval $(generic-package))
