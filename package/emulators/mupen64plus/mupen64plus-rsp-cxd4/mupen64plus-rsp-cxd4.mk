################################################################################
#
# mupen64plus-rsp-cxd4
#
################################################################################
# Version.: Release on Jul 16, 2024
MUPEN64PLUS_RSP_CXD4_VERSION = 2.6.0
MUPEN64PLUS_RSP_CXD4_SITE = $(call github,mupen64plus,mupen64plus-rsp-cxd4,$(MUPEN64PLUS_RSP_CXD4_VERSION))
MUPEN64PLUS_RSP_CXD4_LICENSE = CC0-1.0
MUPEN64PLUS_RSP_CXD4_LICENSE_FILES = COPYING
MUPEN64PLUS_RSP_CXD4_DEPENDENCIES = mupen64plus-core

# Low-level RSP (audio microcode run on the emulated RSP). HLEVIDEO=1 hands
# graphics tasks to the video plugin, as our video plugins (GLideN64,
# Glide64mk2, Rice) are all HLE: without it they would get no display lists.
# The x86 build is suffixed -sse2; install it under the plain name.
define MUPEN64PLUS_RSP_CXD4_BUILD_CMDS
	$(TARGET_CONFIGURE_OPTS) $(MAKE) CXX="$(TARGET_CXX)" CC="$(TARGET_CC)" \
		CROSS_COMPILE="$(STAGING_DIR)/usr/bin/" \
		HOST_CPU="$(MUPEN64PLUS_HOST_CPU)" \
		APIDIR="$(STAGING_DIR)/usr/include/mupen64plus" \
		HLEVIDEO=1 \
		-C $(@D)/projects/unix all OPTFLAGS="$(TARGET_CFLAGS) -O3"
endef

define MUPEN64PLUS_RSP_CXD4_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0644 $(firstword $(wildcard $(@D)/projects/unix/mupen64plus-rsp-cxd4*.so)) \
		$(TARGET_DIR)/usr/lib/mupen64plus/mupen64plus-rsp-cxd4.so
endef

$(eval $(generic-package))
