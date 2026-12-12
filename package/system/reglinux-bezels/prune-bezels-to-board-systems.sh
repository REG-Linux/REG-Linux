#!/bin/sh
# Drop the system bezels of systems this board does not ship.
#
# Bezels are looked up by system name only (regmsg
# lua/generators/lib/bezel/utils.lua: systems/<system>[-<variant>]),
# and every system the board ships has a roms/<system>/ directory in
# datainit, so a bezel whose name matches no roms directory can never
# be used. default* images are kept: they are the fallback for all.
#
# $1: the datainit directory (TARGET_DIR/usr/share/reglinux/datainit)

datainit="$1"
systems="${datainit}/decorations/consoles/systems"

[ -d "${systems}" ] && [ -d "${datainit}/roms" ] || exit 0

for f in "${systems}"/*; do
	[ -f "${f}" ] || continue
	name=$(basename "${f}")
	name="${name%.*}"
	case "${name}" in
	default*) continue ;;
	esac
	[ -d "${datainit}/roms/${name}" ] && continue
	# <system>-<variant> (altdecoration, rotated arcade: mame-90, lynx-270)
	base="${name}"
	keep=0
	while [ "${base%-*}" != "${base}" ]; do
		base="${base%-*}"
		if [ -d "${datainit}/roms/${base}" ]; then
			keep=1
			break
		fi
	done
	[ "${keep}" -eq 1 ] || rm -f "${f}"
done
