################################################################################
#
# reg-udev-rules: extra udev rules for specific joysticks/devices
#
################################################################################

REG_UDEV_RULES_VERSION = 1.0
REG_UDEV_RULES_LICENSE = GPL
REG_UDEV_RULES_SOURCE=

define REG_UDEV_RULES_INSTALL_TARGET_CMDS
	mkdir -p $(TARGET_DIR)/etc/udev/rules.d
	mkdir -p $(TARGET_DIR)/etc/init.d
	$(INSTALL) -m 0644 -D $(BR2_EXTERNAL_REGLINUX_PATH)/package/controllers/reg-udev-rules/rules/*.rules    $(TARGET_DIR)/etc/udev/rules.d/
	$(INSTALL) -m 0755 -D $(BR2_EXTERNAL_REGLINUX_PATH)/package/controllers/reg-udev-rules/S15virtualevents $(TARGET_DIR)/etc/init.d/

	mkdir -p $(TARGET_DIR)/etc/usb_modeswitch.d
	#$(INSTALL) -m 0644 -D $(BR2_EXTERNAL_REGLINUX_PATH)/package/controllers/reg-udev-rules/usb_modeswitch.d/*    $(TARGET_DIR)/etc/usb_modeswitch.d/

	# generate this file cause windows doesn't support file with ':' in git easyly
	(echo "# Logitech G920 Racing Wheel"; echo "DefaultVendor=046d"; echo "DefaultProduct=c261"; echo "MessageEndpoint=01"; echo "ResponseEndpoint=01"; echo "TargetClass=0x03"; echo 'MessageContent="0f00010142"') > $(TARGET_DIR)/etc/usb_modeswitch.d/046d:c261

endef

$(eval $(generic-package))
