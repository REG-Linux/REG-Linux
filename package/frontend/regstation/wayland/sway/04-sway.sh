#!/bin/sh

# sway runs in /run/user/<uid> (xdg.sh) and listens on sway-ipc.<uid>.sock
# there (board/patches/sway/000)
if pgrep -x sway > /dev/null; then
    _uid=$(id -u)
    export XDG_RUNTIME_DIR="/run/user/${_uid}"
    export WAYLAND_DISPLAY=wayland-1
    export SWAYSOCK="${XDG_RUNTIME_DIR}/sway-ipc.${_uid}.sock"
    unset _uid
fi
