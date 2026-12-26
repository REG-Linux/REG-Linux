################################################################################
#
# wheel-calibrator
#
################################################################################
WHEEL_CALIBRATOR_VERSION = 1
WHEEL_CALIBRATOR_LICENSE = GPL-3.0
WHEEL_CALIBRATOR_SOURCE=

define WHEEL_CALIBRATOR_BUILD_CMDS
	$(TARGET_CC) $(TARGET_CFLAGS) $(TARGET_LDFLAGS) -Wall -Wextra \
		-I$(BR2_EXTERNAL_REGLINUX_PATH)/package/controllers/calibrators \
		-o $(@D)/system-wheel-calibrator $(WHEEL_CALIBRATOR_PKGDIR)/system-wheel-calibrator.c
endef

define WHEEL_CALIBRATOR_INSTALL_TARGET_CMDS
	$(INSTALL) -m 0755 -D $(@D)/system-wheel-calibrator $(TARGET_DIR)/usr/bin/system-wheel-calibrator
	# old name, until regmsgd (launcher/wheels.rs) calls system-wheel-calibrator
	ln -sf system-wheel-calibrator $(TARGET_DIR)/usr/bin/batocera-wheel-calibrator
endef

$(eval $(generic-package))
