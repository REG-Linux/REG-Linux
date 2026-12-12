################################################################################
#
# SugarBoxV2
#
################################################################################
# Version: Release on Sep 5, 2026
SUGARBOX_VERSION = v2.2.0
SUGARBOX_SITE = https://github.com/Tom1975/SugarboxV2.git
SUGARBOX_SITE_METHOD=git
SUGARBOX_GIT_SUBMODULES=YES
SUGARBOX_LICENSE = MIT
SUGARBOX_DEPENDENCIES = sdl3
SUGARBOX_SUPPORTS_IN_SOURCE_BUILD = NO

# SDL3 frontend (SugarboxSDL), not the Qt one. It draws through SDL_GPU,
# which is Vulkan on Linux: see Config.in.
# Dear ImGui: the version SugarboxSDL/CMakeLists.txt declares.
SUGARBOX_IMGUI_VERSION = 1.92.9-docking
SUGARBOX_EXTRA_DOWNLOADS = \
	https://github.com/ocornut/imgui/archive/v$(SUGARBOX_IMGUI_VERSION)/imgui-v$(SUGARBOX_IMGUI_VERSION).tar.gz

define SUGARBOX_EXTRACT_IMGUI
	mkdir -p $(@D)/imgui
	$(TAR) -xzf $(SUGARBOX_DL_DIR)/imgui-v$(SUGARBOX_IMGUI_VERSION).tar.gz \
		--strip-components=1 -C $(@D)/imgui
endef
SUGARBOX_POST_EXTRACT_HOOKS += SUGARBOX_EXTRACT_IMGUI

SUGARBOX_CONF_OPTS  = -DCMAKE_BUILD_TYPE=Release
SUGARBOX_CONF_OPTS += -DBUILD_SHARED_LIBS=FALSE
SUGARBOX_CONF_OPTS += -DSUGARBOX_BUILD_QT=OFF
SUGARBOX_CONF_OPTS += -DSUGARBOX_BUILD_SDL=ON
SUGARBOX_CONF_OPTS += -DSUGARBOX_VERSION=$(SUGARBOX_VERSION)
SUGARBOX_CONF_OPTS += -DFETCHCONTENT_FULLY_DISCONNECTED=ON
SUGARBOX_CONF_OPTS += -DFETCHCONTENT_SOURCE_DIR_IMGUI=$(@D)/imgui
SUGARBOX_CONF_OPTS += -DCMAKE_INSTALL_PREFIX="/usr/sugarbox/"

SUGARBOX_CONF_ENV += LDFLAGS=-lpthread

$(eval $(cmake-package))
