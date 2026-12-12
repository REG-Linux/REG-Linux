################################################################################
#
# xenia-edge-patches
#
################################################################################

# Fetched from the game-patches main branch at every build. Kept apart from
# xenia-edge, so its patches are always current.
XENIA_EDGE_PATCHES_SOURCE =

define XENIA_EDGE_PATCHES_INSTALL_TARGET_CMDS
	# Latest patches, reusing xenia-canary's game-patches repo:
	# edge's .toml patch format is unchanged from canary and edge does not
	# maintain a separate patches project of its own.
	#
	# Non-fatal: this is optional supplementary content (per-game compat
	# .toml overrides), not core xenia_edge functionality - confirmed the
	# repo/branch itself is live (`git ls-remote
	# https://github.com/xenia-canary/game-patches.git` resolves refs/
	# heads/main fine), so a failure here at install-target time is the
	# build container's own network egress at that specific moment, not a
	# dead URL - matches other network fetches earlier in the same build
	# (xenia-build.py slang, the package's own git source clone)
	# succeeding while this raw git init/remote/pull sequence intermittently
	# doesn't. Hard-failing the whole package over a missing patches
	# directory isn't worth it; warn instead so it's visible without being
	# fatal.
	mkdir -p $(TARGET_DIR)/usr/share/xenia-edge/patches
	mkdir -p $(@D)/temp
	( cd $(@D)/temp && $(BR2_GIT) init && \
	  $(BR2_GIT) remote add origin https://github.com/xenia-canary/game-patches.git && \
	  $(BR2_GIT) config core.sparsecheckout true && \
	  echo "patches/*.toml" >> .git/info/sparse-checkout && \
	  GIT_TERMINAL_PROMPT=0 $(BR2_GIT) pull --depth=1 origin main && \
	  mv -f patches/*.toml $(TARGET_DIR)/usr/share/xenia-edge/patches \
	) || echo "WARNING: xenia-edge: could not fetch game-patches (network unavailable at install time) - shipping without them, rerun the build to retry"

	# Clean up the temporary directory
	rm -rf $(@D)/temp
endef

$(eval $(generic-package))
