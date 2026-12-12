# sugarbox

Amstrad CPC emulator. Upstream: https://github.com/Tom1975/SugarboxV2

Built with the SDL3 frontend (SugarboxSDL, upstream since v2.2.0), not the
Qt one. SugarboxSDL draws through SDL_GPU, which on Linux means Vulkan, so
the package needs a Vulkan board. The system SDL3 replaces upstream's static
SDL3 fetched at configure time (patch 005); Dear ImGui comes from a hashed
extra download.

Patches: 003 missing include, 004 keep our install prefix, 005 system SDL3.
