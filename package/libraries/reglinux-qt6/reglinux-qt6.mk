################################################################################
#
# reglinux-qt6
#
################################################################################

ifeq ($(BR2_PACKAGE_REGLINUX_QT6_BUILD_FROM_SOURCE),y)
REGLINUX_QT6_DEPENDENCIES += qt6base qt6declarative qt6multimedia qt6shadertools qt6svg qt6tools qt6wayland qt6websockets
REGLINUX_QT6_INSTALL_STAGING = YES

# Hack needed to retrieve the proper staging name directory when packaging
define REGLINUX_QT6_COMPUTE_STAGING_DIR
	echo "host/$(GNU_TARGET_NAME)/sysroot" > "$(BUILD_DIR)/staging.dir"
endef
REGLINUX_QT6_POST_BUILD_HOOKS = REGLINUX_QT6_COMPUTE_STAGING_DIR

else
# Prebuilt Qt6 package

# The prebuilt is chosen by CPU flavour, not by board (package/system/
# prebuilt-cpus.txt, prebuilt-builders.txt). x11: with XORG7 qt6base builds
# with XCB and libQt6Gui.so itself gains a DT_NEEDED on libX11, which no
# XORG7-less board can satisfy; without it QtGui/private/qtx11extras_p.h is
# never installed and pcsx2/kddockwidgets do not compile. So an XORG7 board
# takes "<flavour>_x11" when one is published (cortex_a55_x11, for odroidc5),
# and the ABI check refuses an X11 bundle on a board without XORG7.
REGLINUX_QT6_CPU = $(call reglinux-prebuilt-cpu,qt6,x11)

REGLINUX_QT6_VERSION = 6.10.3
REGLINUX_QT6_SITE = https://github.com/REG-Linux/REG-Qt6-binaries/releases/download/$(REGLINUX_QT6_VERSION)
REGLINUX_QT6_SOURCE = reglinux-qt6-$(REGLINUX_QT6_VERSION)-$(REGLINUX_QT6_CPU).tar.xz

# legal-info: the tarball is a binary, so record the sources tar published
# beside it (upstream Qt archives plus every patch, as built) and take each
# module's licence texts from it, using the module's own _LICENSE_FILES list.
# See package/system/prebuilt-legal-info.inc.
REGLINUX_QT6_LICENSE = LGPL-3.0 or GPL-2.0 or GPL-3.0 (libraries), GPL-3.0 with Qt exception (tools), Apache-2.0, BSD-3-Clause, BSL-1.0, MIT, MPL-2.0 and others (third-party parts)
REGLINUX_QT6_PREBUILT_LICENSE_PKGS = qt6base qt6declarative qt6multimedia qt6shadertools qt6svg qt6tools qt6wayland qt6websockets
REGLINUX_QT6_LICENSE_FILES = $(foreach m,$(REGLINUX_QT6_PREBUILT_LICENSE_PKGS),$(addprefix $(m)/,$($(call UPPERCASE,$(m))_LICENSE_FILES)))
REGLINUX_QT6_ACTUAL_SOURCE_SITE = $(REGLINUX_QT6_SITE)
REGLINUX_QT6_ACTUAL_SOURCE_TARBALL = reglinux-qt6-$(REGLINUX_QT6_VERSION)-sources.tar
REGLINUX_QT6_PRE_LEGAL_INFO_HOOKS += REGLINUX_PREBUILT_LICENSES

REGLINUX_QT6_DEPENDENCIES = host-double-conversion double-conversion host-libb2 libb2 host-pcre2 pcre2 host-zlib zlib icu
REGLINUX_QT6_DEPENDENCIES += fontconfig libglib2 libpng freetype dbus pulseaudio

ifeq ($(BR2_PACKAGE_HAS_LIBGL),y)
REGLINUX_QT6_DEPENDENCIES += libgl
endif

ifeq ($(BR2_PACKAGE_HAS_LIBGLES),y)
REGLINUX_QT6_DEPENDENCIES += libgles
endif

# The prebuilt Qt6Gui(Private) CMake config requires XKB (libxkbcommon, also
# used by the Wayland plugin), not only when Xwayland is on: WSL2 runs plain
# Wayland, and with per-package directories kddockwidgets' configure did not
# see libxkbcommon ("Qt6GuiPrivate could not be found because dependency XKB
# could not be found").
ifeq ($(BR2_PACKAGE_LIBXKBCOMMON),y)
REGLINUX_QT6_DEPENDENCIES += libxkbcommon
endif
ifeq ($(BR2_PACKAGE_REGLINUX_XWAYLAND),y)
REGLINUX_QT6_DEPENDENCIES += libxkbcommon xcb-util-cursor xcb-util-keysyms
endif

REGLINUX_QT6_PRE_DOWNLOAD_HOOKS += REGLINUX_PREBUILT_REQUIRE

define REGLINUX_QT6_INSTALL_TARGET_CMDS
	$(call REGLINUX_PREBUILT_ABI_CHECK,$(DL_DIR)/$(REGLINUX_QT6_DL_SUBDIR)/$(REGLINUX_QT6_SOURCE))
	# extract target folder
	tar xvf $(DL_DIR)/$(REGLINUX_QT6_DL_SUBDIR)/$(REGLINUX_QT6_SOURCE) -C $(HOST_DIR)/../ \
		--exclude=prebuilt.abi
endef

endif

$(eval $(generic-package))
