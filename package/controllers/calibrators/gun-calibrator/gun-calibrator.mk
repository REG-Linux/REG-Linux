################################################################################
#
# gun-calibrator
#
################################################################################
GUN_CALIBRATOR_VERSION = 1
GUN_CALIBRATOR_LICENSE = GPL-3.0
GUN_CALIBRATOR_SOURCE=

define GUN_CALIBRATOR_BUILD_CMDS
	$(TARGET_CC) $(TARGET_CFLAGS) $(TARGET_LDFLAGS) -Wall -Wextra \
		-I$(BR2_EXTERNAL_REGLINUX_PATH)/package/controllers/calibrators \
		-o $(@D)/system-gun-calibrator $(GUN_CALIBRATOR_PKGDIR)/system-gun-calibrator.c -lm
endef

define GUN_CALIBRATOR_INSTALL_TARGET_CMDS
	$(INSTALL) -m 0755 -D $(@D)/system-gun-calibrator $(TARGET_DIR)/usr/bin/system-gun-calibrator
	$(INSTALL) -m 0755 -D $(GUN_CALIBRATOR_PKGDIR)/system-gun-calibrator-daemon $(TARGET_DIR)/usr/bin/system-gun-calibrator-daemon
	$(INSTALL) -m 0644 -D $(GUN_CALIBRATOR_PKGDIR)/99-gun-calibrator.rules $(TARGET_DIR)/etc/udev/rules.d/99-gun-calibrator.rules

endef

$(eval $(generic-package))
