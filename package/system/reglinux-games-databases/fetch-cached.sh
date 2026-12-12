#!/bin/sh
# Download one of the live, unversioned data feeds, check it, and keep the
# last good copy in DL_DIR as a fallback for the next build.
#
# usage: fetch-cached.sh <zip|xml> <url> <cache-file> <out-file>
#
# - Download OK and the file checks out: copy it to <cache-file>, then to
#   <out-file>.
# - Download failed, or the server sent something else (an HTML error page
#   instead of a zip, a truncated file): warn and use <cache-file> if it
#   holds a good copy.
# - No good copy anywhere: fail the build.

set -u

kind=$1
url=$2
cache=$3
out=$4
tmp="$out.part"

check() {
	[ -s "$1" ] || return 1
	case "$kind" in
	zip) unzip -tqq "$1" >/dev/null 2>&1 ;;
	xml) head -c 1024 "$1" | grep -q '<?xml' ;;
	*) echo "fetch-cached.sh: unknown kind '$kind'" >&2; exit 2 ;;
	esac
}

rm -f "$tmp"
wget -q --tries=5 --waitretry=10 --timeout=60 -O "$tmp" "$url"
rc=$?

if [ "$rc" -eq 0 ] && check "$tmp"; then
	mkdir -p "$(dirname "$cache")"
	cp -f "$tmp" "$cache.new" && mv -f "$cache.new" "$cache"
	mv -f "$tmp" "$out"
	exit 0
fi

if [ "$rc" -eq 0 ]; then
	why="the download is not a valid $kind"
else
	why="wget failed with exit code $rc"
fi
rm -f "$tmp"

if check "$cache"; then
	echo "WARNING: $url: $why; using the cached copy from" \
		"$(date -u -r "$cache" '+%Y-%m-%d %H:%M UTC') ($cache)" >&2
	cp -f "$cache" "$out"
	exit 0
fi

echo "ERROR: $url: $why, and there is no good cached copy at $cache" >&2
exit 1
