#!/bin/sh
# Drop the disc databases of systems this board does not ship.
#
# redump-<system>.dat.gz serves only <system>, gametdb-wiitdb.xml.gz only
# wii and gamecube; a board ships a system when datainit has its
# roms/<system>/ directory. mame-stripped.xml.gz is kept: the whole
# arcade family (fbneo, mame cores) reads it.
#
# $1: the datainit directory (TARGET_DIR/usr/share/reglinux/datainit)

datainit="$1"
dbdir="${datainit}/bios/databases"

[ -d "${dbdir}" ] && [ -d "${datainit}/roms" ] || exit 0

for f in "${dbdir}"/redump-*.dat.gz; do
	[ -f "${f}" ] || continue
	name=$(basename "${f}" .dat.gz)
	name="${name#redump-}"
	[ -d "${datainit}/roms/${name}" ] || rm -f "${f}"
done

if [ ! -d "${datainit}/roms/wii" ] && [ ! -d "${datainit}/roms/gamecube" ]; then
	rm -f "${dbdir}/gametdb-wiitdb.xml.gz"
fi
