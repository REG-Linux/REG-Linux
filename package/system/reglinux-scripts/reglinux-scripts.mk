################################################################################
#
# reglinux scripts
#
################################################################################

REGLINUX_SCRIPTS_VERSION = 3
REGLINUX_SCRIPTS_LICENSE = GPL
REGLINUX_SCRIPTS_DEPENDENCIES = pciutils
REGLINUX_SCRIPTS_SOURCE=

REGLINUX_SCRIPTS_PATH = $(BR2_EXTERNAL_REGLINUX_PATH)/package/system/reglinux-scripts

ifeq ($(BR2_PACKAGE_TOR),y)
  REGLINUX_SCRIPTS_POST_INSTALL_TARGET_HOOKS += REGLINUX_SCRIPTS_INSTALL_TOR
endif

# mouse type #
ifeq ($(BR2_PACKAGE_REGLINUX_XWAYLAND),y)
  REGLINUX_SCRIPTS_MOUSE_TYPE=xorg
  REGLINUX_SCRIPTS_POST_INSTALL_TARGET_HOOKS += REGLINUX_SCRIPTS_INSTALL_MOUSE
endif

ifeq ($(BR2_PACKAGE_REGLINUX_SWAY),y)
  REGLINUX_SCRIPTS_MOUSE_TYPE=wayland-sway
  REGLINUX_SCRIPTS_POST_INSTALL_TARGET_HOOKS += REGLINUX_SCRIPTS_INSTALL_MOUSE
endif
###

ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_SM6115)$(BR2_PACKAGE_SYSTEM_TARGET_SM8250)$(BR2_PACKAGE_SYSTEM_TARGET_SM8550),y)
  REGLINUX_SCRIPTS_POST_INSTALL_TARGET_HOOKS += REGLINUX_SCRIPTS_INSTALL_QCOM
endif

define REGLINUX_SCRIPTS_BUILD_CMDS
	$(TARGET_CC) $(TARGET_CFLAGS) $(TARGET_LDFLAGS) -Wall -Wextra \
		-I$(BR2_EXTERNAL_REGLINUX_PATH)/package/controllers/calibrators \
		-o $(@D)/system-spinner-calibrator $(REGLINUX_SCRIPTS_PATH)/scripts/system-spinner-calibrator.c
endef

define REGLINUX_SCRIPTS_INSTALL_TARGET_CMDS
    mkdir -p $(TARGET_DIR)/usr/bin
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-amd-tdp                       $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-autologin                     $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-config                        $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-cores                         $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-es-swissknife                 $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-format                        $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-gameforce                     $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-get-nvidia-list               $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-ikemen                        $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-info                          $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-install                       $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-release                       $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-led-effects                   $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-mount                         $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-overclock                     $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-padsinfo                      $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-part                          $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-planemode                     $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-save-overlay                  $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-services                      $(TARGET_DIR)/usr/bin/
    install -m 0755 $(@D)/system-spinner-calibrator                                       $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-support                       $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-sync                          $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-timezone                      $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-upgrade                       $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-usbmount                      $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-version                       $(TARGET_DIR)/usr/bin/

    mkdir -p $(TARGET_DIR)/usr/share/reglinux/services
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/services/SWAP                                 $(TARGET_DIR)/usr/share/reglinux/services/
endef

define REGLINUX_SCRIPTS_INSTALL_MOUSE
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-mouse.${REGLINUX_SCRIPTS_MOUSE_TYPE} $(TARGET_DIR)/usr/bin/system-mouse
endef

define REGLINUX_SCRIPTS_INSTALL_TOR
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/services/TOR $(TARGET_DIR)/usr/share/reglinux/services/
endef

define REGLINUX_SCRIPTS_INSTALL_ROCKCHIP
    mkdir -p $(TARGET_DIR)/usr/bin/
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/system-rockchip-suspend $(TARGET_DIR)/usr/bin/
endef

define REGLINUX_SCRIPTS_INSTALL_QCOM
    install -m 0755 $(REGLINUX_SCRIPTS_PATH)/scripts/qcom-fan $(TARGET_DIR)/usr/bin/
endef

$(eval $(generic-package))
