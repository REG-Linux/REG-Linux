################################################################################
#
# xemu
#
################################################################################

XEMU_VERSION = v0.8.141
XEMU_SITE = $(call github,xemu-project,xemu,$(XEMU_VERSION))
#XEMU_SITE_METHOD = git
#XEMU_GIT_SUBMODULES = YES
XEMU_LICENSE = GPLv2
XEMU_DEPENDENCIES = host-meson host-cmake host-pkgconf host-python3 host-python-distlib
XEMU_DEPENDENCIES += libcurl libglib2 zlib sdl3 libsamplerate slirp host-python-pyyaml
XEMU_DEPENDENCIES += libpcap libepoxy libgtk3 json-for-modern-cpp libusb

XEMU_EXTRA_DOWNLOADS = https://github.com/xemu-project/xemu-dashboard/releases/download/v20260516-0955/xbox_hdd.qcow2

XEMU_CONF_ENV += PATH="/$(BR2_ARCH)/host/$(BR2_ARCH)-buildroot-linux-gnu/sysroot/usr/bin:$$PATH"

XEMU_CONF_OPTS += --target-list=i386-softmmu
XEMU_CONF_OPTS += --cross-prefix="$(STAGING_DIR)"
XEMU_CONF_OPTS += --extra-cflags="-DXBOX=1 -O3 -Wno-error=redundant-decls -Wno-error=unused-but-set-variable"
XEMU_CONF_OPTS += --extra-ldflags=""
XEMU_CONF_OPTS += --enable-sdl
XEMU_CONF_OPTS += --enable-opengl
XEMU_CONF_OPTS += --enable-trace-backends="nop"
XEMU_CONF_OPTS += --disable-kvm
XEMU_CONF_OPTS += --disable-xen
XEMU_CONF_OPTS += --disable-werror
XEMU_CONF_OPTS += --disable-curl
XEMU_CONF_OPTS += --disable-vnc
XEMU_CONF_OPTS += --disable-vnc-sasl
XEMU_CONF_OPTS += --disable-docs
XEMU_CONF_OPTS += --disable-tools
XEMU_CONF_OPTS += --disable-guest-agent
XEMU_CONF_OPTS += --disable-tpm
XEMU_CONF_OPTS += --disable-rdma
XEMU_CONF_OPTS += --disable-replication
XEMU_CONF_OPTS += --disable-capstone
XEMU_CONF_OPTS += --disable-libiscsi
XEMU_CONF_OPTS += --disable-spice
XEMU_CONF_OPTS += --disable-user
XEMU_CONF_OPTS += --disable-stack-protector
XEMU_CONF_OPTS += --disable-glusterfs
XEMU_CONF_OPTS += --disable-curses
XEMU_CONF_OPTS += --disable-gnutls
XEMU_CONF_OPTS += --disable-nettle
XEMU_CONF_OPTS += --disable-gcrypt
XEMU_CONF_OPTS += --disable-crypto-afalg
XEMU_CONF_OPTS += --disable-virglrenderer
XEMU_CONF_OPTS += --disable-vhost-net
XEMU_CONF_OPTS += --disable-vhost-crypto
XEMU_CONF_OPTS += --disable-vhost-user
XEMU_CONF_OPTS += --disable-virtfs
XEMU_CONF_OPTS += --disable-snappy
XEMU_CONF_OPTS += --disable-bzip2
XEMU_CONF_OPTS += --disable-vde
XEMU_CONF_OPTS += --disable-seccomp
XEMU_CONF_OPTS += --disable-numa
XEMU_CONF_OPTS += --disable-lzo
XEMU_CONF_OPTS += --disable-smartcard
XEMU_CONF_OPTS += --disable-usb-redir
XEMU_CONF_OPTS += --disable-bochs
XEMU_CONF_OPTS += --disable-cloop
XEMU_CONF_OPTS += --disable-dmg
XEMU_CONF_OPTS += --disable-vdi
XEMU_CONF_OPTS += --disable-vvfat
XEMU_CONF_OPTS += --disable-qcow1
XEMU_CONF_OPTS += --disable-qed
XEMU_CONF_OPTS += --disable-parallels
XEMU_CONF_OPTS += --disable-hvf
XEMU_CONF_OPTS += --disable-whpx
XEMU_CONF_OPTS += --with-default-devices
XEMU_CONF_OPTS += --disable-renderdoc

# Vulkan
ifeq ($(BR2_PACKAGE_REGLINUX_VULKAN),y)
XEMU_DEPENDENCIES += vulkan-headers vulkan-loader
endif

# AVX2 flags is no more in latest versions
# AVX2 is only available on x86_64_v3 or more
#ifeq ($(BR2_x86_x86_64_v3),y)
#XEMU_CONF_OPTS += --enable-avx2
#else
#XEMU_CONF_OPTS += --disable-avx2
#endif

define XEMU_CONFIGURE_CMDS
	cd $(@D) && $(TARGET_CONFIGURE_OPTS) ./configure $(XEMU_CONF_OPTS)
endef

define XEMU_BUILD_CMDS
	$(TARGET_CONFIGURE_OPTS) CXX="$(TARGET_CXX)" CC="$(TARGET_CC)" \
		CC_FOR_BUILD="$(TARGET_CC)" GCC_FOR_BUILD="$(TARGET_CC)" \
		CXX_FOR_BUILD="$(TARGET_CXX)" LD_FOR_BUILD="$(TARGET_LD)" \
		    CROSS_COMPILE="$(STAGING_DIR)/usr/bin/" \
            PREFIX="/$(BR2_ARCH)/host/$(BR2_ARCH)-buildroot-linux-gnu/sysroot/" \
            PKG_CONFIG="/$(BR2_ARCH)/host/$(BR2_ARCH)-buildroot-linux-gnu/sysroot/usr/bin/pkg-config" \
		$(MAKE) -C $(@D)
endef

define XEMU_INSTALL_TARGET_CMDS
	# Binaries
	cp $(@D)/build/qemu-system-i386 $(TARGET_DIR)/usr/bin/xemu

	# XEmu app data
	mkdir -p $(TARGET_DIR)/usr/share/xemu/data
	cp $(@D)/data/* $(TARGET_DIR)/usr/share/xemu/data/
	cp $(XEMU_DL_DIR)/xbox_hdd.qcow2 $(TARGET_DIR)/usr/share/xemu/data/
endef

#define XEMU_VERSION_DETAILS
#    $(BR2_GIT) -C $(XEMU_DL_DIR)/git rev-parse HEAD 2>/dev/null | tr -d '\n' > $(@D)/XEMU_COMMIT
#    $(BR2_GIT) -C $(XEMU_DL_DIR)/git symbolic-ref --short HEAD | cut -d'/' -f2- > $(@D)/XEMU_BRANCH
#    $(BR2_GIT) -C $(XEMU_DL_DIR)/git describe --tags --match 'v*' | cut -c 2- | tr -d '\n' > $(@D)/XEMU_VERSION
#endef

# Meson subprojects. configure would fetch them with git; download them
# here instead so they are hashed and cached in DL_DIR. Revisions are the
# ones pinned in subprojects/*.wrap of the xemu release.
XEMU_IMGUI_REV = b911105fca3ca1b025706dd168e5798070f143a1
XEMU_IMPLOT_REV = 8553562dbb2025fd520f4bed57b094767b96c670
XEMU_GENCONFIG_REV = 42f85f9a2457e61d7e32542c07723565a284fcd6
XEMU_TOMLPLUSPLUS_VERSION = 3.5.1
XEMU_GLSLANG_VERSION = 16.7.0
XEMU_XXHASH_VERSION = 0.8.3
XEMU_XXHASH_WRAP = xxhash_$(XEMU_XXHASH_VERSION)-1
XEMU_KEYCODEMAPDB_REV = f5772a62ec52591ff6870b7e8ef32482371f22c6
XEMU_NV2A_VSH_CPU_REV = 89315e8eff62605d2a96fe14429ebeac1dacaa8c
XEMU_SOFTFLOAT_REV = 0a5ad290c6b287f6605bb99a35ad0842c1e61aa5
XEMU_TESTFLOAT_REV = e7af9751d9f9fd3b47911f51a5cfd08af256a9ab
XEMU_VOLK_VERSION = 1.4.350
XEMU_SPIRV_REFLECT_VERSION = vulkan-sdk-1.4.363.0
XEMU_VMA_VERSION = 3.5.0
# libchdr for CHD support (005 patch, subprojects/libchdr.wrap)
XEMU_LIBCHDR_REV = 72db197125ab29f1ef3bec4066884ec0e10851c8

XEMU_SUBPROJECTS = \
	https://github.com/xemu-project/imgui/archive/$(XEMU_IMGUI_REV)/imgui-$(XEMU_IMGUI_REV).tar.gz \
	https://github.com/xemu-project/implot/archive/$(XEMU_IMPLOT_REV)/implot-$(XEMU_IMPLOT_REV).tar.gz \
	https://github.com/mborgerson/genconfig/archive/$(XEMU_GENCONFIG_REV)/genconfig-$(XEMU_GENCONFIG_REV).tar.gz \
	https://github.com/marzer/tomlplusplus/archive/refs/tags/v$(XEMU_TOMLPLUSPLUS_VERSION)/tomlplusplus-$(XEMU_TOMLPLUSPLUS_VERSION).tar.gz \
	https://github.com/KhronosGroup/glslang/archive/refs/tags/$(XEMU_GLSLANG_VERSION)/glslang-$(XEMU_GLSLANG_VERSION).tar.gz \
	https://github.com/mesonbuild/wrapdb/releases/download/$(XEMU_XXHASH_WRAP)/xxHash-$(XEMU_XXHASH_VERSION).tar.gz \
	https://gitlab.com/qemu-project/keycodemapdb/-/archive/$(XEMU_KEYCODEMAPDB_REV)/keycodemapdb-$(XEMU_KEYCODEMAPDB_REV).tar.gz \
	https://github.com/xemu-project/nv2a_vsh_cpu/archive/$(XEMU_NV2A_VSH_CPU_REV)/nv2a_vsh_cpu-$(XEMU_NV2A_VSH_CPU_REV).tar.gz \
	https://gitlab.com/qemu-project/berkeley-softfloat-3/-/archive/$(XEMU_SOFTFLOAT_REV)/berkeley-softfloat-3-$(XEMU_SOFTFLOAT_REV).tar.gz \
	https://gitlab.com/qemu-project/berkeley-testfloat-3/-/archive/$(XEMU_TESTFLOAT_REV)/berkeley-testfloat-3-$(XEMU_TESTFLOAT_REV).tar.gz \
	https://github.com/zeux/volk/archive/refs/tags/$(XEMU_VOLK_VERSION)/volk-$(XEMU_VOLK_VERSION).tar.gz \
	https://github.com/KhronosGroup/SPIRV-Reflect/archive/refs/tags/$(XEMU_SPIRV_REFLECT_VERSION)/SPIRV-Reflect-$(XEMU_SPIRV_REFLECT_VERSION).tar.gz \
	https://github.com/GPUOpen-LibrariesAndSDKs/VulkanMemoryAllocator/archive/refs/tags/v$(XEMU_VMA_VERSION)/VulkanMemoryAllocator-$(XEMU_VMA_VERSION).tar.gz \
	https://github.com/rtissera/libchdr/archive/$(XEMU_LIBCHDR_REV)/libchdr-$(XEMU_LIBCHDR_REV).tar.gz

XEMU_EXTRA_DOWNLOADS += $(XEMU_SUBPROJECTS) \
	https://github.com/mesonbuild/wrapdb/releases/download/$(XEMU_XXHASH_WRAP)/$(XEMU_XXHASH_WRAP)_patch.zip

# subproject directory name, archive name (as downloaded)
define XEMU_EXTRACT_SUBPROJECT
	mkdir -p $(@D)/subprojects/$(1)
	$(TAR) -xzf $(XEMU_DL_DIR)/$(2) --strip-components=1 -C $(@D)/subprojects/$(1)
endef

define XEMU_EXTRACT_SUBPROJECTS
	$(call XEMU_EXTRACT_SUBPROJECT,imgui,imgui-$(XEMU_IMGUI_REV).tar.gz)
	$(call XEMU_EXTRACT_SUBPROJECT,implot,implot-$(XEMU_IMPLOT_REV).tar.gz)
	$(call XEMU_EXTRACT_SUBPROJECT,genconfig,genconfig-$(XEMU_GENCONFIG_REV).tar.gz)
	$(call XEMU_EXTRACT_SUBPROJECT,tomlplusplus,tomlplusplus-$(XEMU_TOMLPLUSPLUS_VERSION).tar.gz)
	$(call XEMU_EXTRACT_SUBPROJECT,glslang,glslang-$(XEMU_GLSLANG_VERSION).tar.gz)
	$(call XEMU_EXTRACT_SUBPROJECT,xxHash-$(XEMU_XXHASH_VERSION),xxHash-$(XEMU_XXHASH_VERSION).tar.gz)
	$(UNZIP) -o $(XEMU_DL_DIR)/$(XEMU_XXHASH_WRAP)_patch.zip -d $(@D)/subprojects
	$(call XEMU_EXTRACT_SUBPROJECT,keycodemapdb,keycodemapdb-$(XEMU_KEYCODEMAPDB_REV).tar.gz)
	$(call XEMU_EXTRACT_SUBPROJECT,nv2a_vsh_cpu,nv2a_vsh_cpu-$(XEMU_NV2A_VSH_CPU_REV).tar.gz)
	$(call XEMU_EXTRACT_SUBPROJECT,berkeley-softfloat-3,berkeley-softfloat-3-$(XEMU_SOFTFLOAT_REV).tar.gz)
	cp $(@D)/subprojects/packagefiles/berkeley-softfloat-3/* $(@D)/subprojects/berkeley-softfloat-3
	$(call XEMU_EXTRACT_SUBPROJECT,berkeley-testfloat-3,berkeley-testfloat-3-$(XEMU_TESTFLOAT_REV).tar.gz)
	cp $(@D)/subprojects/packagefiles/berkeley-testfloat-3/* $(@D)/subprojects/berkeley-testfloat-3
	$(call XEMU_EXTRACT_SUBPROJECT,volk,volk-$(XEMU_VOLK_VERSION).tar.gz)
	$(call XEMU_EXTRACT_SUBPROJECT,SPIRV-Reflect,SPIRV-Reflect-$(XEMU_SPIRV_REFLECT_VERSION).tar.gz)
	$(call XEMU_EXTRACT_SUBPROJECT,VulkanMemoryAllocator,VulkanMemoryAllocator-$(XEMU_VMA_VERSION).tar.gz)
	$(call XEMU_EXTRACT_SUBPROJECT,libchdr,libchdr-$(XEMU_LIBCHDR_REV).tar.gz)
endef

XEMU_POST_EXTRACT_HOOKS += XEMU_EXTRACT_SUBPROJECTS

# libchdr has no meson.build; meson only applies the wrap's patch_directory
# when it fetches the subproject itself, so copy it in. Post-patch: the
# packagefiles come from the 005 patch.
define XEMU_LIBCHDR_MESON_BUILD
	cp $(@D)/subprojects/packagefiles/libchdr/meson.build $(@D)/subprojects/libchdr/
endef

XEMU_POST_PATCH_HOOKS += XEMU_LIBCHDR_MESON_BUILD

$(eval $(autotools-package))
