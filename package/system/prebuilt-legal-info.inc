################################################################################
#
# legal-info for packages installed from a REG-Linux prebuilt bundle
#
# Loaded via external.mk. The bundle (<PKG>_SOURCE) is a binary, so a prebuilt
# package points legal-info at the matching sources tar its CI publishes beside
# it, and takes its licence texts from that tar too:
#
#   <PKG>_ACTUAL_SOURCE_SITE    = <release URL>
#   <PKG>_ACTUAL_SOURCE_TARBALL = <name>-sources-<version>.tar
#   <PKG>_PREBUILT_LICENSE_PKGS = llvm clang ...   packages whose texts to unpack
#   <PKG>_LICENSE_FILES         = llvm/LICENSE.TXT ...   <pkg>/<path> as built
#   <PKG>_PRE_LEGAL_INFO_HOOKS += REGLINUX_PREBUILT_LICENSES
#
# Host variants inherit _LICENSE and _LICENSE_FILES, but not the other four.
# The sources tar is fetched only by legal-info, never by a normal build. It
# holds the upstream archives and every patch applied as built, plus the
# licenses/ and host-licenses/ dirs of that build (scripts/ci-legal-info.sh in
# REG-llvm-binaries and REG-Qt6-binaries).
#
################################################################################

# Runs inside <pkg>-legal-info, where PKG is set and $(@D) is not the build dir.
# Each <pkg>-<version>/ licence dir lands in $(<PKG>_DIR)/<pkg>/; a package
# that has both a host and a target dir gets the same texts twice, which is
# harmless. [0-9] keeps llvm from also matching llvm-cmake-*.
define REGLINUX_PREBUILT_LICENSES
	$(foreach p,$($(PKG)_PREBUILT_LICENSE_PKGS),\
		tar -xf $($(PKG)_DL_DIR)/$($(PKG)_ACTUAL_SOURCE_TARBALL) -C $($(PKG)_DIR) \
			--wildcards '*licenses/$(p)-[0-9]*' \
			--transform='s|^\(host-\)\{0,1\}licenses/$(p)-[0-9][^/]*/|$(p)/|'$(sep))
endef
