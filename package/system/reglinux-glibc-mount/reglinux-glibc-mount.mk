################################################################################
#
# reglinux-glibc-mount
#
# Read-only rootfs side of the glibc sidecar: mountpoints, loader links,
# mount helper and boot script. The sidecars themselves live in /userdata.
#
################################################################################

REGLINUX_GLIBC_MOUNT_VERSION = 1.0
REGLINUX_GLIBC_MOUNT_SOURCE =
REGLINUX_GLIBC_MOUNT_LICENSE = GPL

# aarch64 boards also take the 32-bit sidecar, for 32-bit ports; glibc ones
# only that
ifeq ($(BR2_TOOLCHAIN_USES_GLIBC),y)
REGLINUX_GLIBC_MOUNT_ARCHS = armhf
else ifeq ($(BR2_aarch64),y)
REGLINUX_GLIBC_MOUNT_ARCHS = aarch64 armhf
else
REGLINUX_GLIBC_MOUNT_ARCHS = armhf
endif

# The sidecar release this image expects (its VERSION file): the helper reports
# an older one as outdated
REGLINUX_GLIBC_MOUNT_EXPECTED = $(GLIBC_SIDECAR_TAG)

define REGLINUX_GLIBC_MOUNT_LINK_aarch64
	mkdir -p $(TARGET_DIR)/usr/glibc $(TARGET_DIR)/lib64
	ln -sfn /usr/glibc/lib/ld-linux-aarch64.so.1 $(TARGET_DIR)/lib/ld-linux-aarch64.so.1
	ln -sfn /usr/glibc/lib/ld-linux-aarch64.so.1 $(TARGET_DIR)/lib64/ld-linux-aarch64.so.1
endef

define REGLINUX_GLIBC_MOUNT_LINK_armhf
	mkdir -p $(TARGET_DIR)/usr/glibc32
	ln -sfn /usr/glibc32/lib/ld-linux-armhf.so.3 $(TARGET_DIR)/lib/ld-linux-armhf.so.3
endef

define REGLINUX_GLIBC_MOUNT_INSTALL_TARGET_CMDS
	$(foreach a,$(REGLINUX_GLIBC_MOUNT_ARCHS),$(REGLINUX_GLIBC_MOUNT_LINK_$(a))$(sep))
	$(INSTALL) -D -m 0755 $(REGLINUX_GLIBC_MOUNT_PKGDIR)/reglinux-glibc-mount \
		$(TARGET_DIR)/usr/bin/reglinux-glibc-mount
	$(INSTALL) -D -m 0755 $(REGLINUX_GLIBC_MOUNT_PKGDIR)/S13glibc \
		$(TARGET_DIR)/etc/init.d/S13glibc
	mkdir -p $(TARGET_DIR)/usr/share/reglinux
	echo "$(REGLINUX_GLIBC_MOUNT_ARCHS)" > $(TARGET_DIR)/usr/share/reglinux/glibc-sidecar.archs
	echo "$(REGLINUX_GLIBC_MOUNT_EXPECTED)" > $(TARGET_DIR)/usr/share/reglinux/glibc-sidecar.version
endef

$(eval $(generic-package))
