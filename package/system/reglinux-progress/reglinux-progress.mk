################################################################################
#
# reglinux-progress
#
################################################################################

REGLINUX_PROGRESS_VERSION = 1.0
REGLINUX_PROGRESS_SITE = $(REGLINUX_PROGRESS_PKGDIR)/src
REGLINUX_PROGRESS_SITE_METHOD = local
REGLINUX_PROGRESS_LICENSE = GPL-2.0-or-later
REGLINUX_PROGRESS_DEPENDENCIES = sdl2 sdl2_ttf host-pkgconf

define REGLINUX_PROGRESS_BUILD_CMDS
	$(TARGET_CC) $(TARGET_CFLAGS) $(TARGET_LDFLAGS) -std=gnu99 -Wall \
		-o $(@D)/reglinux-progress $(@D)/reglinux-progress.c \
		$$($(PKG_CONFIG_HOST_BINARY) --cflags --libs sdl2 SDL2_ttf)
endef

define REGLINUX_PROGRESS_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(@D)/reglinux-progress \
		$(TARGET_DIR)/usr/bin/reglinux-progress
endef

$(eval $(generic-package))
