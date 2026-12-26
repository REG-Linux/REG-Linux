include $(sort $(wildcard $(BR2_EXTERNAL_REGLINUX_PATH)/package/*/*.inc))
include $(sort $(wildcard $(BR2_EXTERNAL_REGLINUX_PATH)/package/*/*/*/*.mk $(BR2_EXTERNAL_REGLINUX_PATH)/package/*/*/*.mk $(BR2_EXTERNAL_REGLINUX_PATH)/package/*/*.mk $(BR2_EXTERNAL_REGLINUX_PATH)/package/batocera/*/*.mk $(BR2_EXTERNAL_REGLINUX_PATH)/package/batocera/*/*/*.mk $(BR2_EXTERNAL_REGLINUX_PATH)/package/batocera/*/*/*/*.mk $(BR2_EXTERNAL_REGLINUX_PATH)/package/batocera/*/*/*/*/*.mk))

# Libretro core licence classes: every package's <PKG>_LICENSE, one
# "<package> <licence>" line, for the post-build step that writes
# /usr/share/reglinux/core-licences (board/scripts/core-licences.py)
define REGLINUX_PACKAGE_LICENCES
	$(file >$(BUILD_DIR)/reglinux-package-licences.txt,$(foreach p,$(PACKAGES),$(p) $($(call UPPERCASE,$(p))_LICENSE)$(sep)))
endef
TARGET_FINALIZE_HOOKS += REGLINUX_PACKAGE_LICENCES

# Licence texts in the image (Buildroot's legal-info only fills
# output/legal-info): each package installs its <PKG>_LICENSE_FILES to
# /usr/share/licenses/<package>/ in its own install-target step, so they are
# in its .files-list.txt. A file its
# build dir lacks (prebuilt bundles) is skipped.
define REGLINUX_INSTALL_LICENCE_FILES
	$(foreach f,$($(PKG)_LICENSE_FILES),\
		$(if $(wildcard $($(PKG)_DIR)/$(f)),\
			$(INSTALL) -m 0644 -D $($(PKG)_DIR)/$(f) \
				$(TARGET_DIR)/usr/share/licenses/$($(PKG)_RAWNAME)/$(f)$(sep)))
endef
$(foreach p,$(PACKAGES),\
	$(eval $(call UPPERCASE,$(p))_POST_INSTALL_TARGET_HOOKS += REGLINUX_INSTALL_LICENCE_FILES))
