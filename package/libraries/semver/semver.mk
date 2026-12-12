################################################################################
#
# semver
#
################################################################################
# Pinned to the tag Ymir builds against (vcpkg/ports/neargye-semver).
# Ymir is the only consumer and calls semver::detail::compare_parsed(),
# whose signature changed between v1.0.0-rc (3 args, Ymir <= 0.3) and
# v1.0.x (2 args, Ymir 0.4): bump both together.
SEMVER_VERSION = v1.0.1
SEMVER_SITE = $(call github,Neargye,semver,$(SEMVER_VERSION))
SEMVER_LICENSE = MIT

SEMVER_SUPPORTS_IN_SOURCE_BUILD = NO
SEMVER_INSTALL_STAGING = YES

SEMVER_CONF_OPTS  = -DCMAKE_BUILD_TYPE=Release
# Header-only. This tag turns examples and tests on whenever it is the
# top-level project, which it always is here, and 'perform tests' means
# running target binaries on the build host.
SEMVER_CONF_OPTS += -DSEMVER_OPT_INSTALL=ON
SEMVER_CONF_OPTS += -DSEMVER_OPT_BUILD_EXAMPLES=OFF
SEMVER_CONF_OPTS += -DSEMVER_OPT_BUILD_TESTS=OFF

$(eval $(cmake-package))
