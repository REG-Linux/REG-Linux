################################################################################
#
# cubeb
#
################################################################################
# Version: Commits on Mar 13, 2026
CUBEB_VERSION = 1b7de400134aac33d9c6b59ac1be9ddbf86d16eb
CUBEB_SITE = https://github.com/mozilla/cubeb.git
CUBEB_LICENSE = ISC
CUBEB_LICENSE_FILES = LICENSE
CUBEB_CPE_ID_VENDOR = mozilla
CUBEB_SITE_METHOD = git
CUBEB_GIT_SUBMODULES = YES

# Core dependencies
CUBEB_DEPENDENCIES = speexdsp
CUBEB_CONF_OPTS = -DCMAKE_BUILD_TYPE=Release
CUBEB_CONF_OPTS += -DBUILD_SHARED_LIBS=ON
CUBEB_CONF_OPTS += -DBUILD_TESTS=OFF
CUBEB_CONF_OPTS += -DBUILD_TOOLS=OFF
CUBEB_CONF_OPTS += -DUSE_SANITIZERS=OFF
CUBEB_CONF_OPTS += -DBUILD_RUST_LIBS=OFF

# cubeb has no per-backend options: it builds every backend whose header it
# finds. Pre-set the USE_* results so the Kconfig choice decides.
ifeq ($(BR2_PACKAGE_CUBEB_BACKEND_ALSA),y)
CUBEB_DEPENDENCIES += alsa-lib
CUBEB_CONF_OPTS += -DUSE_ALSA=ON
else
CUBEB_CONF_OPTS += -DUSE_ALSA=OFF
endif

ifeq ($(BR2_PACKAGE_CUBEB_BACKEND_PULSEAUDIO),y)
CUBEB_DEPENDENCIES += pulseaudio
CUBEB_CONF_OPTS += -DUSE_PULSE=ON
else
CUBEB_CONF_OPTS += -DUSE_PULSE=OFF
endif

ifeq ($(BR2_PACKAGE_CUBEB_BACKEND_JACK),y)
CUBEB_DEPENDENCIES += jack2
CUBEB_CONF_OPTS += -DUSE_JACK=ON
else
CUBEB_CONF_OPTS += -DUSE_JACK=OFF
endif

CUBEB_CONF_OPTS += -DUSE_SNDIO=OFF -DUSE_AAUDIO=OFF

CUBEB_INSTALL_STAGING = YES

$(eval $(cmake-package))
