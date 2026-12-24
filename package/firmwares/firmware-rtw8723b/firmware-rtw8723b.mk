################################################################################
#
# firmware-rtw8723b
#
################################################################################
# Realtek RTL8723BS Wi-Fi firmware for the rtw88 driver (Tinker Board,
# RK3288). Newer than buildroot's linux-firmware: the one file, at the
# linux-firmware commit that added it.
FIRMWARE_RTW8723B_VERSION = 9f04ff1e66905750cd6a89fd26f294a006ff1c54
FIRMWARE_RTW8723B_SITE = https://gitlab.com/kernel-firmware/linux-firmware/-/raw/$(FIRMWARE_RTW8723B_VERSION)/rtw88
FIRMWARE_RTW8723B_SOURCE = rtw8723b_fw.bin
FIRMWARE_RTW8723B_LICENSE = Redistributable (LICENCE.rtlwifi_firmware.txt)

define FIRMWARE_RTW8723B_EXTRACT_CMDS
	cp $(FIRMWARE_RTW8723B_DL_DIR)/rtw8723b_fw.bin $(@D)/
endef

define FIRMWARE_RTW8723B_INSTALL_TARGET_CMDS
	$(INSTALL) -m 0644 -D $(@D)/rtw8723b_fw.bin \
		$(TARGET_DIR)/lib/firmware/rtw88/rtw8723b_fw.bin
endef

$(eval $(generic-package))
