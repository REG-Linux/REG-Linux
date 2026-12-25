################################################################################
#
# libretro-anybor
#
################################################################################
# Version: Commits on Dec 24, 2026 (0.3.138)
LIBRETRO_ANYBOR_VERSION = 844e0386c2b352de04713e472bcdb45265e13579
LIBRETRO_ANYBOR_SITE = $(call github,retrodiv,AnyBOR-libretro,$(LIBRETRO_ANYBOR_VERSION))
# engines 3400 and 3741: no sale without the OpenBOR Team's permission
# one line: board/scripts/core-licences.py reads it and must get "nc"
LIBRETRO_ANYBOR_LICENSE = BSD-3-Clause, OpenBOR-3400 non-commercial, OpenBOR-3741 non-commercial, BSD-2-Clause, ISC, MIT, Zlib, Libpng-2.0, CC0-1.0, Public Domain
LIBRETRO_ANYBOR_LICENSE_FILES = LICENSE LICENSES.md NOTICE.txt
LIBRETRO_ANYBOR_DEPENDENCIES = host-python3 host-pkgconf

LIBRETRO_ANYBOR_MAKE_ENV = \
	CONFIGURE_HOST=$(GNU_TARGET_NAME) \
	CONFIGURE_BUILD=$(GNU_HOST_NAME) \
	NUMPROC=$(PARALLEL_JOBS)

ifeq ($(BR2_x86_64),y)
LIBRETRO_ANYBOR_TARGET = linux-x86_64
LIBRETRO_ANYBOR_DEPENDENCIES += host-nasm
LIBRETRO_ANYBOR_MAKE_ENV += NASM=$(HOST_DIR)/bin/nasm
else ifeq ($(BR2_aarch64),y)
LIBRETRO_ANYBOR_TARGET = linux-aarch64
else ifeq ($(BR2_RISCV_64),y)
LIBRETRO_ANYBOR_TARGET = linux-riscv64
else ifeq ($(BR2_arm),y)
LIBRETRO_ANYBOR_TARGET = linux-armhf
else ifeq ($(BR2_mipsel),y)
LIBRETRO_ANYBOR_TARGET = linux-mipsel
endif

# its libraries come with the source
define LIBRETRO_ANYBOR_BUILD_CMDS
	$(TARGET_CONFIGURE_OPTS) $(LIBRETRO_ANYBOR_MAKE_ENV) \
		$(MAKE) -C $(@D) PYTHON=$(HOST_DIR)/bin/python3 \
		TARGET=$(LIBRETRO_ANYBOR_TARGET)
endef

# Not in libretro-core-info yet: ship the core's own .info
define LIBRETRO_ANYBOR_INSTALL_TARGET_CMDS
	$(INSTALL) -D $(@D)/anybor_libretro.so \
		$(TARGET_DIR)/usr/lib/libretro/anybor_libretro.so
	$(INSTALL) -m 0644 -D $(@D)/anybor_libretro.info \
		$(TARGET_DIR)/usr/share/libretro/info/anybor_libretro.info
endef

$(eval $(generic-package))
