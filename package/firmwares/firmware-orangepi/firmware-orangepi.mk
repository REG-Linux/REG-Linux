################################################################################
#
# firmware-orangepi
#
################################################################################
# Version.: Commits on Mar 19, 2025
FIRMWARE_ORANGEPI_VERSION = db5e86200ae592c467c4cfa50ec0c66cbc40b158
FIRMWARE_ORANGEPI_SITE = $(call github,orangepi-xunlong,firmware,$(FIRMWARE_ORANGEPI_VERSION))

FIRMWARE_ORANGEPI_TARGET_DIR=$(TARGET_DIR)/lib/firmware/

define FIRMWARE_ORANGEPI_INSTALL_TARGET_CMDS
	mkdir -p $(FIRMWARE_ORANGEPI_TARGET_DIR)
	cp -a $(@D)/* $(FIRMWARE_ORANGEPI_TARGET_DIR)/
	# The UWE5622 driver looks in uwe5622/ first, then retries after 1 s
	# and falls back to the top level, where this tree ships the blob.
	mkdir -p $(FIRMWARE_ORANGEPI_TARGET_DIR)/uwe5622
	ln -sf ../wcnmodem.bin $(FIRMWARE_ORANGEPI_TARGET_DIR)/uwe5622/wcnmodem.bin
endef

$(eval $(generic-package))
