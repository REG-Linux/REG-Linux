################################################################################
#
# reglinux-keys
#
################################################################################

REGLINUX_KEYS_VERSION = 1.0
REGLINUX_KEYS_SOURCE =
REGLINUX_KEYS_LICENSE = GPL-2.0+

# default.keys, and <board model>.keys for the boards that differ
define REGLINUX_KEYS_INSTALL_TARGET_CMDS
	mkdir -p $(TARGET_DIR)/usr/share/regmsg/keys
	$(INSTALL) -m 0644 $(REGLINUX_KEYS_PKGDIR)/keys/*.keys $(TARGET_DIR)/usr/share/regmsg/keys/
endef

$(eval $(generic-package))
