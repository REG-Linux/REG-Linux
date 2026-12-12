################################################################################
#
# Rclone
#
################################################################################

RCLONE_VERSION = v1.76.1
RCLONE_SITE = $(call github,rclone,rclone,$(RCLONE_VERSION))
RCLONE_LICENSE = GPLv2
RCLONE_DEPENDENCIES =
# goftp.io, the vanity import path of rclone's FTP server module, no longer
# answers, so Buildroot's GOPROXY=direct vendoring fails. The Go module proxy
# still serves it. $(PKG)_GO_ENV comes after GOPROXY=direct in the download
# environment, so this wins.
RCLONE_GO_ENV = GOPROXY=https://proxy.golang.org

define RCLONE_BUILD_CMDS
	cd $(@D) && $(HOST_GO_TARGET_ENV) CGO_ENABLED=0 GO111MODULE=on $(GO_BIN) build -trimpath -gcflags="all=-l -B" -ldflags="-s -w"
endef

define RCLONE_INSTALL_TARGET_CMDS
	mkdir -p $(TARGET_DIR)/usr/bin

	$(INSTALL) -D $(@D)/rclone $(TARGET_DIR)/usr/bin/rclone
endef

$(eval $(golang-package))
