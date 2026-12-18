################################################################################
#
# xpad-noone
#
################################################################################
# Version: Commits on Dec 18, 2026
XPAD_NOONE_VERSION = f5b82c75932dd99d5041e25b6de2a58d3cd2a076
XPAD_NOONE_SITE = $(call github,forkymcforkface,xpad-noone,$(XPAD_NOONE_VERSION))
XPAD_NOONE_DEPENDENCIES = libusb

XPAD_NOONE_USER_EXTRA_CFLAGS = -w

XPAD_NOONE_MODULE_MAKE_OPTS = \
	KCFLAGS="$$KCFLAGS $(XPAD_NOONE_USER_EXTRA_CFLAGS)"

define XPAD_NOONE_MODPROBE_CMD
	$(INSTALL) -D -m 0644 $(XPAD_NOONE_PKGDIR)/xpad_noone.conf $(TARGET_DIR)/etc/modprobe.d/xpad_noone.conf
endef

XPAD_NOONE_POST_INSTALL_TARGET_HOOKS += XPAD_NOONE_MODPROBE_CMD

$(eval $(kernel-module))
$(eval $(generic-package))
