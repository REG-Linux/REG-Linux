################################################################################
#
# REG-Linux System
#
################################################################################

REGLINUX_SYSTEM_SOURCE=

# ID_VERSION is YY.MM.P, the stable release a build leads to; RELEASE_TYPE:
#   stable -> 26.12.0                           (GitHub release marked "latest")
#   beta.N -> 26.12.0-beta.1                    (GitHub release marked "prerelease")
#   dev    -> 26.12.0-dev-<commit>              (never released on GitHub)
# The GitHub tag is the version. A release need not carry every board: each
# board updates to the newest release with its files (system-release).

REGLINUX_SYSTEM_ID_VERSION = 26.12.0
# Set with RELEASE_TYPE=... on the make command line (both Makefiles).
REGLINUX_SYSTEM_RELEASE_TYPE = $(or $(call qstrip,$(BR2_PACKAGE_REGLINUX_SYSTEM_RELEASE_TYPE)),dev)
ifeq ($(BR2_PACKAGE_REGLINUX_SYSTEM),y)
ifeq ($(filter dev stable beta.%,$(REGLINUX_SYSTEM_RELEASE_TYPE)),)
$(error RELEASE_TYPE must be dev, beta.N or stable, not "$(REGLINUX_SYSTEM_RELEASE_TYPE)")
endif
endif
REGLINUX_SYSTEM_VERSION = $(REGLINUX_SYSTEM_ID_VERSION)$(if $(filter stable,$(REGLINUX_SYSTEM_RELEASE_TYPE)),,-$(REGLINUX_SYSTEM_RELEASE_TYPE))
REGLINUX_SYSTEM_DATE_TIME = $(shell date "+%Y/%m/%d %H:%M")
REGLINUX_SYSTEM_DATE = $(shell date "+%Y/%m/%d")
REGLINUX_SYSTEM_DEPENDENCIES = tzdata

# s922x: the odroid-go-ultra u-boot (built at post-image) needs an
# arm-none-eabi compiler for its Cortex-M SCP task (bl301)
ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_S922X),y)
REGLINUX_SYSTEM_DEPENDENCIES += host-arm-gnu-toolchain
endif

# x86_64 targets
ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_X86_64),y)
	REGLINUX_SYSTEM_ARCH=x86_64
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_X86_64_V3),y)
	REGLINUX_SYSTEM_ARCH=x86_64_v3
# Rockchip targets
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_RK3128),y)
	REGLINUX_SYSTEM_ARCH=rk3128
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_RK3288),y)
	REGLINUX_SYSTEM_ARCH=rk3288
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_RK3326),y)
	REGLINUX_SYSTEM_ARCH=rk3326
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_RK3328),y)
	REGLINUX_SYSTEM_ARCH=rk3328
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_RK3399),y)
	REGLINUX_SYSTEM_ARCH=rk3399
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_RK3568),y)
	REGLINUX_SYSTEM_ARCH=rk3568
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_RK3576),y)
	REGLINUX_SYSTEM_ARCH=rk3576
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_RK3588),y)
	REGLINUX_SYSTEM_ARCH=rk3588
# Allwinner targets
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_CHA),y)
	REGLINUX_SYSTEM_ARCH=h3
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_H3),y)
	REGLINUX_SYSTEM_ARCH=h3
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_SUN50I),y)
	REGLINUX_SYSTEM_ARCH=sun50i
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_H616),y)
	REGLINUX_SYSTEM_ARCH=h616
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_H700),y)
	REGLINUX_SYSTEM_ARCH=h700
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_T527),y)
	REGLINUX_SYSTEM_ARCH=t527
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_A133),y)
	REGLINUX_SYSTEM_ARCH=a133
# Amlogic targets
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_S812),y)
	REGLINUX_SYSTEM_ARCH=s812
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_S905),y)
	REGLINUX_SYSTEM_ARCH=s905
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_S905GEN2),y)
	REGLINUX_SYSTEM_ARCH=s905gen2
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_S905GEN3),y)
	REGLINUX_SYSTEM_ARCH=s905gen3
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_S922X),y)
	REGLINUX_SYSTEM_ARCH=s922x
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_A3GEN2),y)
	REGLINUX_SYSTEM_ARCH=a3gen2
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_ODROIDC5),y)
	REGLINUX_SYSTEM_ARCH=odroidc5
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_S9GEN4),y)
	REGLINUX_SYSTEM_ARCH=s9gen4
# Samsung Exynos targets
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_XU4),y)
	REGLINUX_SYSTEM_ARCH=odroidxu4
# Raspberry Pi targets
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_BCM2835),y)
	REGLINUX_SYSTEM_ARCH=bcm2835
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_BCM2836),y)
	REGLINUX_SYSTEM_ARCH=bcm2836
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_BCM2837),y)
	REGLINUX_SYSTEM_ARCH=bcm2837
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_BCM2711),y)
	REGLINUX_SYSTEM_ARCH=bcm2711
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_BCM2712),y)
	REGLINUX_SYSTEM_ARCH=bcm2712
# Qualcomm targets
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_SDM845),y)
	REGLINUX_SYSTEM_ARCH=sdm845
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_SM6115),y)
	REGLINUX_SYSTEM_ARCH=sm6115
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_QCS6490),y)
	REGLINUX_SYSTEM_ARCH=qcs6490
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_SM8250),y)
	REGLINUX_SYSTEM_ARCH=sm8250
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_SM8550),y)
	REGLINUX_SYSTEM_ARCH=sm8550
# NVIDIA Tegra targets
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_L4T),y)
	REGLINUX_SYSTEM_ARCH=l4t
# RISC-V targets
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_JH7110)$(BR2_PACKAGE_SYSTEM_TARGET_K1)$(BR2_PACKAGE_SYSTEM_TARGET_K3)$(BR2_PACKAGE_SYSTEM_TARGET_TH1520),y)
	REGLINUX_SYSTEM_ARCH=riscv
# Intel/Altera FPGA SoC targets
else ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_DE10NANO),y)
	REGLINUX_SYSTEM_ARCH=de10nano
else
	REGLINUX_SYSTEM_ARCH=unknown
endif

ifneq (,$(findstring dev,$(REGLINUX_SYSTEM_VERSION)))
	REGLINUX_SYSTEM_BUILD_ID = \
		"$(shell cd $(BR2_EXTERNAL_REGLINUX_PATH) && git rev-parse --short HEAD)"
else
	REGLINUX_SYSTEM_BUILD_ID =
endif

define REGLINUX_SYSTEM_INSTALL_LOGS_SERVICE
	$(INSTALL) -m 0755 -D $(BR2_EXTERNAL_REGLINUX_PATH)/package/system/reglinux-system/LOGS $(TARGET_DIR)/usr/share/reglinux/services/LOGS
	# on by default: in the image default and in boards with their own list
	sed -i "s/^/LOGS /" $(TARGET_DIR)/usr/share/reglinux/services.default
	find $(TARGET_DIR)/usr/share/reglinux/sysconfigs -type f -name 'system.conf.*' \
		-exec sed -i "s/^system\.services=/system.services=LOGS /" {} +
endef

# USB network link (ssh root@10.55.0.1): the boot key starts it, the list shows
# it in the menu.
define REGLINUX_SYSTEM_ENABLE_USB_NET
	sed -i "s/^system\.usb\.gadget\.net=.*/system.usb.gadget.net=1/" $(BINARIES_DIR)/system-boot.conf
	sed -i "s/$$/ USB_GADGET_NET/" $(TARGET_DIR)/usr/share/reglinux/services.default
	find $(TARGET_DIR)/usr/share/reglinux/sysconfigs -type f -name 'system.conf.*' \
		-exec sed -i "/^system\.services=/s/$$/ USB_GADGET_NET/" {} +
endef

# Security stays off by default in every release type (root password
# "linux", guest samba), as in Batocera; users turn it on in
# NETWORK & SERVICES > SECURITY. system.security.enabled is a boot-only key
# (system-boot.conf), not a system.conf one.
ifneq (,$(filter dev beta.%,$(REGLINUX_SYSTEM_RELEASE_TYPE)))
	REGLINUX_SYSTEM_POST_INSTALL_TARGET_HOOKS += REGLINUX_SYSTEM_INSTALL_LOGS_SERVICE
ifeq ($(BR2_PACKAGE_REGLINUX_USBGADGET),y)
	REGLINUX_SYSTEM_POST_INSTALL_TARGET_HOOKS += REGLINUX_SYSTEM_ENABLE_USB_NET
endif
endif

define REGLINUX_SYSTEM_INSTALL_TARGET_CMDS

	# version/arch
	mkdir -p $(TARGET_DIR)/usr/share/reglinux
	echo -n "$(REGLINUX_SYSTEM_ARCH)" > $(TARGET_DIR)/usr/share/reglinux/system.arch
	echo $(REGLINUX_SYSTEM_VERSION)$(if $(REGLINUX_SYSTEM_BUILD_ID),-$(REGLINUX_SYSTEM_BUILD_ID)) \
		$(REGLINUX_SYSTEM_DATE_TIME) > \
		$(TARGET_DIR)/usr/share/reglinux/system.version

	# datainit
	mkdir -p $(TARGET_DIR)/usr/share/reglinux
	rsync -arv $(BR2_EXTERNAL_REGLINUX_PATH)/package/system/reglinux-system/datainit/ $(TARGET_DIR)/usr/share/reglinux/datainit/
	mkdir -p $(TARGET_DIR)/usr/share/reglinux/datainit/system
	cp $(BR2_EXTERNAL_REGLINUX_PATH)/package/system/reglinux-system/system.conf $(TARGET_DIR)/usr/share/reglinux/datainit/system/system.conf

	# system-boot.conf
	$(INSTALL) -D -m 0644 \
		$(BR2_EXTERNAL_REGLINUX_PATH)/package/system/reglinux-system/system-boot.conf \
		$(BINARIES_DIR)/system-boot.conf

	# services on by default, for boards whose sysconfig has no system.services
	$(INSTALL) -m 0644 -D $(BR2_EXTERNAL_REGLINUX_PATH)/package/system/reglinux-system/services.default $(TARGET_DIR)/usr/share/reglinux/services.default

	# sysconfigs (default system.conf for boards)
	mkdir -p $(TARGET_DIR)/usr/share/reglinux/sysconfigs
	if test -d \
		$(BR2_EXTERNAL_REGLINUX_PATH)/package/system/reglinux-system/sysconfigs/${REGLINUX_SYSTEM_ARCH}; \
		then cp -pr \
		$(BR2_EXTERNAL_REGLINUX_PATH)/package/system/reglinux-system/sysconfigs/${REGLINUX_SYSTEM_ARCH}/* \
		$(TARGET_DIR)/usr/share/reglinux/sysconfigs; fi

	# mounts
	mkdir -p $(TARGET_DIR)/boot $(TARGET_DIR)/overlay $(TARGET_DIR)/userdata

	# variables
	mkdir -p $(TARGET_DIR)/etc/profile.d
	cp $(BR2_EXTERNAL_REGLINUX_PATH)/package/system/reglinux-system/xdg.sh \
		$(TARGET_DIR)/etc/profile.d/xdg.sh
	cp $(BR2_EXTERNAL_REGLINUX_PATH)/package/system/reglinux-system/dbus.sh \
		$(TARGET_DIR)/etc/profile.d/dbus.sh

	# list of modules that doesnt like suspend
	mkdir -p $(TARGET_DIR)/etc/pm/config.d
	echo 'SUSPEND_MODULES="rtw88_8822ce snd_pci_acp5x"' > $(TARGET_DIR)/etc/pm/config.d/config
endef

$(eval $(generic-package))
