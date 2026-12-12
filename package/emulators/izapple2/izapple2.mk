################################################################################
#
# izapple2
#
################################################################################
IZAPPLE2_VERSION = v2.6.0
IZAPPLE2_SITE = $(call github,ivanizag,izapple2,$(IZAPPLE2_VERSION))
IZAPPLE2_LICENSE = GPLv3
IZAPPLE2_DEPENDENCIES = sdl2

# izapple2 builds in module mode. Keep this local to izapple2: redefining
# HOST_GO_COMMON_ENV here changed the Go environment of every Go package.
# Later assignments win, so this overrides the matching HOST_GO_TARGET_ENV ones.
IZAPPLE2_GO_MOD_ENV = \
	GOFLAGS="-mod=mod -modcacherw" \
	GOPROXY=https://proxy.golang.org \
	GOMODCACHE="$(@D)"

define IZAPPLE2_BUILD_CMDS
	cd $(@D) && $(HOST_GO_TARGET_ENV) $(IZAPPLE2_GO_MOD_ENV) $(GO_BIN) build
	cd $(@D)/frontend/a2sdl && $(HOST_GO_TARGET_ENV) $(IZAPPLE2_GO_MOD_ENV) $(GO_BIN) build
endef

define IZAPPLE2_INSTALL_TARGET_CMDS
	mkdir -p $(TARGET_DIR)/usr/bin
	$(INSTALL) -D $(@D)/frontend/a2sdl/a2sdl $(TARGET_DIR)/usr/bin/izapple2
	$(TARGET_STRIP) $(TARGET_DIR)/usr/bin/izapple2
endef

$(eval $(golang-package))
