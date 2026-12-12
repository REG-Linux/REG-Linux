################################################################################
#
# rtl8189es
#
################################################################################

RTL8189ES_VERSION = f4712611578312fcd67795a0d43d78eb70378238
RTL8189ES_SITE = $(call github,jwrdegoede,rtl8189ES_linux,$(RTL8189ES_VERSION))
RTL8189ES_LICENSE = GPL-2.0

# The driver Makefile forces CONFIG_CONCURRENT_MODE: it then registers a
# second station (wlan1) and iwd connects both to the same AP, which breaks
# the traffic on wlan0. USER_EXTRA_CFLAGS comes last on the command line.
RTL8189ES_MODULE_MAKE_OPTS = \
	CONFIG_RTL8189ES=m \
	KVER=$(LINUX_VERSION_PROBED) \
	KSRC=$(LINUX_DIR) \
	USER_EXTRA_CFLAGS="-Wno-error -UCONFIG_CONCURRENT_MODE"

ifeq ($(BR2_ENABLE_RUNTIME_DEBUG),)
RTL8189ES_MODULE_MAKE_OPTS += CONFIG_RTW_DEBUG=n
endif

define RTL8189ES_LINUX_CONFIG_FIXUPS
	$(call KCONFIG_ENABLE_OPT,CONFIG_NET)
	$(call KCONFIG_ENABLE_OPT,CONFIG_INET)
	$(call KCONFIG_ENABLE_OPT,CONFIG_WIRELESS)
	$(call KCONFIG_ENABLE_OPT,CONFIG_CFG80211)
	$(call KCONFIG_ENABLE_OPT,CONFIG_MMC)
endef

$(eval $(kernel-module))
$(eval $(generic-package))
