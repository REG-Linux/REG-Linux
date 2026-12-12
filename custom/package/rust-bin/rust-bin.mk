################################################################################
#
# rust-bin
#
################################################################################

# When updating this version, check whether support/download/cargo-post-process
# still generates the same archives.
RUST_BIN_VERSION = 1.98.1
RUST_BIN_SITE = https://static.rust-lang.org/dist
RUST_BIN_LICENSE = Apache-2.0 or MIT
RUST_BIN_LICENSE_FILES = LICENSE-APACHE LICENSE-MIT

HOST_RUST_BIN_PROVIDES = host-rustc

HOST_RUST_BIN_SOURCE = rust-$(RUST_BIN_VERSION)-$(RUSTC_HOST_NAME).tar.xz

# Only when rust-bin is the selected compiler: host-rust (built from source)
# pulls host-rust-bin in purely as its bootstrap and builds the target std
# itself. Tier 3 targets such as mipsel-unknown-linux-musl have no published
# rust-std tarball at all, so fetching one here 404s the build.
ifeq ($(BR2_PACKAGE_HOST_RUSTC_TARGET_ARCH_SUPPORTS)-$(BR2_PACKAGE_HOST_RUST_BIN),y-y)
# reglinux - mipsel-unknown-linux-musl (jz4770) is Tier 3: no official std.
# REG-rust-std builds one with this same official rustc, hard-float (fpxx)
# like the board's C side; see custom/package/pkg-rust.mk for the matching
# rustflags. Its top directory is rust-std-<version>-<target>, as upstream.
# (RUSTC_TARGET_NAME is not set yet here: rustc.mk is parsed after this file.)
ifeq ($(BR2_mipsel)$(BR2_TOOLCHAIN_USES_MUSL),yy)
HOST_RUST_BIN_EXTRA_DOWNLOADS += https://github.com/REG-Linux/REG-rust-std/releases/download/$(RUST_BIN_VERSION)/reg-rust-std-$(RUST_BIN_VERSION)-mipsel-unknown-linux-musl-fpxx.tar.xz
else
HOST_RUST_BIN_EXTRA_DOWNLOADS += rust-std-$(RUST_BIN_VERSION)-$(RUSTC_TARGET_NAME).tar.xz
endif
endif

# reglinux - bare-metal core/alloc for Apple Silicon's m1n1 bootloader
# (package/boot/asahi-m1n1), which is a no_std aarch64 binary
ifeq ($(BR2_PACKAGE_ASAHI_M1N1),y)
HOST_RUST_BIN_EXTRA_DOWNLOADS += rust-std-$(RUST_BIN_VERSION)-aarch64-unknown-none-softfloat.tar.xz
define HOST_RUST_BIN_INSTALL_LIBSTD_BAREMETAL
	(cd $(@D)/std/rust-std-$(RUST_BIN_VERSION)-aarch64-unknown-none-softfloat; \
		./install.sh $(HOST_RUST_BIN_INSTALL_COMMON_OPTS))
endef
endif

# reglinux - Rust standard library sources for kernels built with
# CONFIG_RUST (Asahi: the Apple GPU and other drivers are Rust). The kernel
# builds core/alloc itself from <sysroot>/lib/rustlib/src/rust/library.
ifeq ($(BR2_PACKAGE_SYSTEM_TARGET_ASAHI),y)
HOST_RUST_BIN_EXTRA_DOWNLOADS += rust-src-$(RUST_BIN_VERSION).tar.xz
define HOST_RUST_BIN_INSTALL_SRC
	(cd $(@D)/std/rust-src-$(RUST_BIN_VERSION); \
		./install.sh $(HOST_RUST_BIN_INSTALL_COMMON_OPTS))
endef
endif

HOST_RUST_BIN_LIBSTD_HOST_PREFIX = rust-std-$(RUSTC_HOST_NAME)

define HOST_RUST_BIN_LIBSTD_EXTRACT
	mkdir -p $(@D)/std
	$(foreach f,$(HOST_RUST_BIN_EXTRA_DOWNLOADS), \
		$(call suitable-extractor,$(f)) $(HOST_RUST_BIN_DL_DIR)/$(notdir $(f)) | \
			$(TAR) -C $(@D)/std $(TAR_OPTIONS) -
	)
	mkdir -p $(@D)/rustc/lib/rustlib/$(RUSTC_HOST_NAME)/lib
	cp -al $(@D)/$(HOST_RUST_BIN_LIBSTD_HOST_PREFIX)/lib/rustlib/$(RUSTC_HOST_NAME)/lib/* \
		$(@D)/rustc/lib/rustlib/$(RUSTC_HOST_NAME)/lib/
endef

HOST_RUST_BIN_POST_EXTRACT_HOOKS += HOST_RUST_BIN_LIBSTD_EXTRACT

HOST_RUST_BIN_INSTALL_COMMON_OPTS = \
	--prefix=$(HOST_DIR) \
	--disable-ldconfig

HOST_RUST_BIN_INSTALL_OPTS = \
	$(HOST_RUST_BIN_INSTALL_COMMON_OPTS) \
	--components=rustc,cargo,rust-std-$(RUSTC_HOST_NAME)

define HOST_RUST_BIN_INSTALL_RUSTC
	(cd $(@D); \
		./install.sh $(HOST_RUST_BIN_INSTALL_OPTS))
endef

ifeq ($(BR2_PACKAGE_HOST_RUSTC_TARGET_ARCH_SUPPORTS)-$(BR2_PACKAGE_HOST_RUST_BIN),y-y)
define HOST_RUST_BIN_INSTALL_LIBSTD_TARGET
	(cd $(@D)/std/rust-std-$(RUST_BIN_VERSION)-$(RUSTC_TARGET_NAME); \
		./install.sh $(HOST_RUST_BIN_INSTALL_COMMON_OPTS))
endef
endif

define HOST_RUST_BIN_INSTALL_CMDS
	$(HOST_RUST_BIN_INSTALL_RUSTC)
	$(HOST_RUST_BIN_INSTALL_LIBSTD_TARGET)
	$(HOST_RUST_BIN_INSTALL_LIBSTD_BAREMETAL)
	$(HOST_RUST_BIN_INSTALL_SRC)
endef

HOST_RUST_BIN_POST_INSTALL_HOOKS += HOST_RUST_INSTALL_CARGO_CONFIG

$(eval $(host-generic-package))
