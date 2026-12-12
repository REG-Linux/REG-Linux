################################################################################
#
# Roshambo
#
################################################################################

ROSHAMBO_VERSION = 2.0
ROSHAMBO_SITE = $(ROSHAMBO_PKGDIR)
ROSHAMBO_SITE_METHOD = local
ROSHAMBO_LICENSE = GPL-2.0+

define ROSHAMBO_BUILD_CMDS
	$(TARGET_CC) $(TARGET_CFLAGS) $(TARGET_LDFLAGS) -Wall -Wextra \
		-o $(@D)/roshambo-case $(@D)/roshambo-case.c
endef

define ROSHAMBO_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(@D)/roshambo-case $(TARGET_DIR)/usr/bin/roshambo-case
	$(INSTALL) -D -m 0755 $(@D)/S14roshambo $(TARGET_DIR)/etc/init.d/S14roshambo
endef

$(eval $(generic-package))
