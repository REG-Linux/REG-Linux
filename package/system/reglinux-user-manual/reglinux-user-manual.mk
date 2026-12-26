################################################################################
#
# reglinux-user-manual
#
################################################################################

REGLINUX_USER_MANUAL_VERSION = 1.0
REGLINUX_USER_MANUAL_SITE = $(REGLINUX_USER_MANUAL_PKGDIR)
REGLINUX_USER_MANUAL_SITE_METHOD = local
REGLINUX_USER_MANUAL_LICENSE = CC-BY-SA-4.0
REGLINUX_USER_MANUAL_LICENSE_FILES = LICENSE COPYRIGHT

define REGLINUX_USER_MANUAL_INSTALL_TARGET_CMDS
	$(INSTALL) -m 0644 -D $(@D)/user-manual.pdf $(TARGET_DIR)/usr/share/reglinux/doc/user-manual.pdf
	$(INSTALL) -m 0644 -D -t $(TARGET_DIR)/usr/share/reglinux/doc $(@D)/translations/user-manual.*.pdf
endef

$(eval $(generic-package))
