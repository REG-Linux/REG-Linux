################################################################################
#
# CPU flavour and ABI check for REG-Linux prebuilt bundles
#
# Loaded via external.mk, and included directly by llvm-project.mk, which is
# parsed before the external tree; the guard makes the second include a no-op.
#
#   REGLINUX_PREBUILT_CPU           this board's flavour (prebuilt-cpus.txt)
#   $(call reglinux-prebuilt-cpu,<bundle>[,x11])
#                                   flavour to download for <bundle>
#                                   (llvm, qt6, mame, scummvm): the board's
#                                   own if published, else its fallback, else
#                                   "unsupported-<flavour>". With x11 and
#                                   XORG7, "<flavour>_x11" is tried first.
#   REGLINUX_PREBUILT_REQUIRE       pre-download hook: stop with a clear error
#                                   instead of a 404 on "unsupported-*"
#   $(call REGLINUX_PREBUILT_ABI_CHECK,<tarball>)
#                                   refuse a bundle built for another libc, a
#                                   newer GCC or with X11 on a board without it
#
################################################################################

ifndef REGLINUX_PREBUILT_CPU_INC
REGLINUX_PREBUILT_CPU_INC := 1

# The Kconfig copy of the path is quoted: qstrip, or include and $(shell) break
REGLINUX_PREBUILT_DIR := $(call qstrip,$(BR2_EXTERNAL_REGLINUX_PATH))/package/system

# "symbol:flavour" words, in file order ("\043" is '#': a literal one would
# start a make comment)
REGLINUX_PREBUILT_CPU_TABLE := $(shell awk 'substr($$1, 1, 1) != "\043" && NF >= 2 { print $$1 ":" $$2 }' \
	$(REGLINUX_PREBUILT_DIR)/prebuilt-cpus.txt)

REGLINUX_PREBUILT_CPU := $(or $(firstword $(foreach e,$(REGLINUX_PREBUILT_CPU_TABLE),\
	$(if $(filter y,$($(firstword $(subst :, ,$(e))))),$(lastword $(subst :, ,$(e)))))),unknown)

# Published flavours per bundle, read once from the builder table
$(foreach b,llvm qt6 mame scummvm,\
	$(eval REGLINUX_PREBUILT_FLAVOURS_$(b) := $$(shell awk -v b=$(b) \
		'substr($$$$1, 1, 1) != "\043" && $$$$1 != "none" { for (i = 3; i <= NF; i++) if ($$$$i == b) print $$$$1 }' \
		$(REGLINUX_PREBUILT_DIR)/prebuilt-builders.txt)))

# Where a board with no bundle of its own goes. Only towards a flavour whose
# code the board can run: ARMv9 cortex-x3 runs ARMv8.2 cortex_a76_a55 code,
# RVV boards run plain rv64gc code.
REGLINUX_PREBUILT_FALLBACK_cortex_x3 = cortex_a76_a55
REGLINUX_PREBUILT_FALLBACK_riscv_rvv = riscv

reglinux-prebuilt-cpu = $(or \
	$(firstword $(foreach c,\
		$(if $(and $(2),$(BR2_PACKAGE_XORG7)),$(REGLINUX_PREBUILT_CPU)_x11) \
		$(REGLINUX_PREBUILT_CPU) \
		$(REGLINUX_PREBUILT_FALLBACK_$(REGLINUX_PREBUILT_CPU)),\
		$(filter $(c),$(REGLINUX_PREBUILT_FLAVOURS_$(1))))),\
	unsupported-$(REGLINUX_PREBUILT_CPU))

define REGLINUX_PREBUILT_REQUIRE
	$(if $(findstring unsupported-,$($(PKG)_SOURCE)),\
		$(error $(PKG): no prebuilt bundle for CPU flavour \
			'$(REGLINUX_PREBUILT_CPU)' (package/system/prebuilt-builders.txt). \
			Build it from source, or publish one with scripts/linux/prebuild/prebuild.sh))
endef

REGLINUX_PREBUILT_LIBC = $(if $(BR2_TOOLCHAIN_USES_GLIBC),glibc,$(if $(BR2_TOOLCHAIN_USES_MUSL),musl,uclibc))

define REGLINUX_PREBUILT_ABI_CHECK
	$(REGLINUX_PREBUILT_DIR)/prebuilt-abi-check.sh $(1) \
		$(REGLINUX_PREBUILT_LIBC) "$(call qstrip,$(BR2_GCC_VERSION))" \
		$(if $(BR2_PACKAGE_XORG7),y,n)
endef

endif
