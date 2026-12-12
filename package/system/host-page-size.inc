################################################################################
#
# Page size of the target kernel, in bytes, for packages that must know it at
# build time (PCSX2 refuses to start on a mismatch; others size JIT caches).
#
# Loaded via external.mk. Buildroot's BR2_ARM64_PAGE_SIZE_* is the single
# source of truth: linux.mk forces the kernel's CONFIG_ARM64_*K_PAGES from it,
# whatever the board's kernel config says. Every non-aarch64 target is 4K.
#
#   PCSX2_CONF_OPTS += -DHOST_PAGE_SIZE=$(REGLINUX_HOST_PAGE_SIZE)
#
################################################################################

REGLINUX_HOST_PAGE_SIZE = $(if $(BR2_ARM64_PAGE_SIZE_64K),65536,$(if $(BR2_ARM64_PAGE_SIZE_16K),16384,4096))
