################################################################################
#
# DuckStation Qt (AppImage) - Rolling release
#
################################################################################
# Upstream keeps the Linux AppImages only on the rolling "latest" tag: the
# numbered v0.1-NNNNN releases lose them after a few days (v0.1-11894 and
# v0.1-12777 now carry only Windows/macOS files), so a pinned tag 404s.
# Moving target: no hash possible. DUCKSTATION_REFRESH_APPIMAGE below fetches
# a fresh copy on every download step; the DL_DIR copy is only a fallback.
DUCKSTATION_VERSION = latest
ifeq ($(BR2_arm),y)
DUCKSTATION_SOURCE = DuckStation-armhf.AppImage
else ifeq ($(BR2_aarch64),y)
DUCKSTATION_SOURCE = DuckStation-arm64.AppImage
else ifeq ($(BR2_x86_x86_64_v3),y)
DUCKSTATION_SOURCE = DuckStation-x64.AppImage
else ifeq ($(BR2_x86_64),y)
DUCKSTATION_SOURCE = DuckStation-x64-SSE2.AppImage
endif
DUCKSTATION_SITE = https://github.com/stenzek/duckstation/releases/download/$(DUCKSTATION_VERSION)
DUCKSTATION_LICENSE = CC-BY-NC-ND

# Buildroot skips the download when the file is already in DL_DIR, which
# would keep a stale AppImage forever (the file name never changes). Fetch
# a fresh copy first and swap it in only when the download succeeded; on
# failure keep the cached copy (or let the normal download report the error
# when there is none).
define DUCKSTATION_REFRESH_APPIMAGE
	mkdir -p $(DUCKSTATION_DL_DIR)
	if $(call qstrip,$(BR2_WGET)) -O $(DUCKSTATION_DL_DIR)/.$(DUCKSTATION_SOURCE).new \
		$(DUCKSTATION_SITE)/$(DUCKSTATION_SOURCE) && \
		test -s $(DUCKSTATION_DL_DIR)/.$(DUCKSTATION_SOURCE).new; then \
		mv -f $(DUCKSTATION_DL_DIR)/.$(DUCKSTATION_SOURCE).new \
			$(DUCKSTATION_DL_DIR)/$(DUCKSTATION_SOURCE); \
	else \
		rm -f $(DUCKSTATION_DL_DIR)/.$(DUCKSTATION_SOURCE).new; \
		echo "duckstation: download failed, using the DL_DIR copy if any"; \
	fi
endef
DUCKSTATION_PRE_DOWNLOAD_HOOKS += DUCKSTATION_REFRESH_APPIMAGE

define DUCKSTATION_EXTRACT_CMDS
        mkdir -p $(@D) && \
        cd $(@D) && \
        cp $(DL_DIR)/$(DUCKSTATION_DL_SUBDIR)/$(DUCKSTATION_SOURCE) $(@D)/
endef

define DUCKSTATION_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(@D)/$(DUCKSTATION_SOURCE) $(TARGET_DIR)/usr/duckstation/DuckStation.AppImage
	# Expose the AppImage under its emulator name in /usr/bin so regmsgd's
	# capability scan detects it (it only scans /usr/bin) and the launcher
	# resolver honours psx.emulator=duckstation instead of falling back to
	# libretro. The generator's BIN still points at the real AppImage path.
	ln -sf /usr/duckstation/DuckStation.AppImage $(TARGET_DIR)/usr/bin/duckstation
endef

$(eval $(generic-package))
