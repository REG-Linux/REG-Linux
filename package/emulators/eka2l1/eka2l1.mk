################################################################################
#
# EKA2L1
#
################################################################################
# Version: Commits on Nov 2, 2026 (includes EKA2L1#916 and #981)
EKA2L1_VERSION = bf97228c4cb63b0852be693c6f697229e213cd91
EKA2L1_SITE = https://github.com/EKA2L1/EKA2L1.git
EKA2L1_SITE_METHOD = git
EKA2L1_GIT_SUBMODULES = YES
EKA2L1_LICENSE = GPL-3.0
EKA2L1_LICENSE_FILES = LICENSE
EKA2L1_DEPENDENCIES = reglinux-qt6 ffmpeg sdl2 wayland

EKA2L1_SUPPORTS_IN_SOURCE_BUILD = NO

EKA2L1_CONF_OPTS += -DCMAKE_BUILD_TYPE=Release
EKA2L1_CONF_OPTS += -DBUILD_SHARED_LIBS=OFF
EKA2L1_CONF_OPTS += -DBUILD_STATIC_LIBS=ON
EKA2L1_CONF_OPTS += -DEKA2L1_ENABLE_SCRIPTING_ABILITY=OFF
EKA2L1_CONF_OPTS += -DEKA2L1_BUILD_TOOLS=OFF
EKA2L1_CONF_OPTS += -DEKA2L1_BUILD_TESTS=OFF
EKA2L1_CONF_OPTS += -DEKA2L1_ENABLE_DISCORD_RICH_PRESENCE=OFF
EKA2L1_CONF_OPTS += -DEKA2L1_ENABLE_QT_CAMERA=OFF
EKA2L1_CONF_OPTS += -DENABLE_PROGRAMS=OFF # for mbedtls
# Bundled freetype: Symbian fonts need none of these; do not let it pick
# whatever the staging dir happens to have
EKA2L1_CONF_OPTS += -DFT_DISABLE_PNG=ON -DFT_DISABLE_BZIP2=ON -DFT_DISABLE_BROTLI=ON
# The system FFmpeg (patch 0001), with the EPOC Record demuxer and the
# opencore AMR-NB encoder EKA2L1's own FFmpeg build has (board/patches/ffmpeg)
EKA2L1_CONF_OPTS += -DEKA2L1_USE_SYSTEM_FFMPEG=ON

define EKA2L1_INSTALL_TARGET_CMDS
    mkdir -p $(TARGET_DIR)/usr/eka2l1 $(TARGET_DIR)/usr/bin
    $(TARGET_STRIP) $(@D)/buildroot-build/bin/eka2l1_qt
    cp -R $(@D)/buildroot-build/bin/* \
                $(TARGET_DIR)/usr/eka2l1/
    ln -sf /usr/eka2l1/eka2l1_qt $(TARGET_DIR)/usr/bin/eka2l1
endef

$(eval $(cmake-package))
