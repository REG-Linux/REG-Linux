################################################################################
#
# dxc
#
################################################################################

# Microsoft DirectX Shader Compiler: HLSL -> SPIR-V (and DXIL), host tool only.
# Official prebuilt Linux x86_64 release (glibc >= 2.38: fine in the
# reglinux-build container, Ubuntu 24.04). Nothing goes to the target.
DXC_VERSION = 1.10.2611
DXC_RELEASE_DATE = 2026_11_25
DXC_SITE = https://github.com/microsoft/DirectXShaderCompiler/releases/download/v$(DXC_VERSION)
DXC_SOURCE = linux_dxc_$(DXC_RELEASE_DATE).x86_x64.tar.gz
# Per the release notes LICENSE-LLVM.txt covers every file but d3d12shader.h
# (MIT). The tarball also carries LICENSE-MS.txt (Microsoft terms, Windows
# only), which goes with libdxil.so, the DXIL validator: we only emit SPIR-V,
# so libdxil.so is not installed.
DXC_LICENSE = NCSA (LLVM)
DXC_LICENSE_FILES = LICENSE-LLVM.txt
# The tarball has no top-level directory.
DXC_STRIP_COMPONENTS = 0

# bin/dxc finds libdxcompiler.so through RPATH $ORIGIN/../lib.
define HOST_DXC_INSTALL_CMDS
	$(INSTALL) -D -m 0755 $(@D)/bin/dxc $(HOST_DIR)/bin/dxc
	$(INSTALL) -D -m 0755 $(@D)/lib/libdxcompiler.so $(HOST_DIR)/lib/libdxcompiler.so
endef

$(eval $(host-generic-package))
