################################################################################
#
# zftpd
#
################################################################################
ZFTPD_VERSION = v1.7.1
ZFTPD_SITE = $(call github,seregonwar,zftpd,$(ZFTPD_VERSION))
ZFTPD_LICENSE = MIT
ZFTPD_LICENSE_FILES = LICENSE

ZFTPD_LIBS = -lpthread
# 64-bit atomics (pal_alloc.c, transfer_manager.c) are libatomic calls on
# targets without native 8-byte atomics (32-bit MIPS / jz4770).
ifeq ($(BR2_TOOLCHAIN_HAS_SYNC_8)$(BR2_TOOLCHAIN_HAS_LIBATOMIC),y)
ZFTPD_LIBS += -latomic
endif

define ZFTPD_BUILD_CMDS
	$(SED) 's/-Werror//' $(@D)/Makefile
	cp $(BR2_EXTERNAL_REGLINUX_PATH)/package/utils/zftpd/event_loop_epoll.c $(@D)/src/
	$(MAKE) -C $(@D) TARGET=linux CC="$(TARGET_CC)" ENABLE_ZHTTPD=1 \
		PLATFORM_LIBS="$(ZFTPD_LIBS)"
endef

define ZFTPD_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 \
		$$(find $(@D)/build/linux -maxdepth 2 -name '*.elf' | head -1) \
		$(TARGET_DIR)/usr/bin/zftpd
endef

$(eval $(generic-package))
