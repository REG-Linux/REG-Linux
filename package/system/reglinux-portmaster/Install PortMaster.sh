#!/bin/bash
#
# Ports entry offered while PortMaster isn't installed (reglinux-portmaster offer).
# On success PortMaster's installer replaces it with PortMaster.sh; on failure it
# stays, and /userdata/system/logs/reglinux-portmaster.log says why.
#
# The install itself is "reglinux-portmaster install", unchanged. This script
# only watches it and shows its progress with reglinux-progress: the step from
# the install log, the bytes from the files being downloaded, against the sizes
# the server announces. If reglinux-progress is missing or cannot open the
# screen, the install runs exactly the same, without a picture.
#

# REG_PM_ROOT puts every path under another root, as in reglinux-portmaster
# (for testing; REG_PM_BIN then points at the reglinux-portmaster to run).
R="${REG_PM_ROOT:-}"
PM="${REG_PM_BIN:-/usr/bin/reglinux-portmaster}"
LOG="$R/userdata/system/logs/reglinux-portmaster.log"
GLIBC_DIR="$R/userdata/system/glibc"
CACHE_DIR="$R/userdata/system/cache"
ARCHS="$(cat "$R/usr/share/reglinux/glibc-sidecar.archs" 2>/dev/null)"
[ -f "$R/usr/share/reglinux/portmaster.conf" ] && . "$R/usr/share/reglinux/portmaster.conf"

STATUS="$(mktemp /tmp/portmaster-progress.XXXXXX)" || STATUS=/tmp/portmaster-progress
UI=""

say() {
	echo "$1|$2|$3" >> "$STATUS"
}

cleanup() {
	[ -n "$UI" ] && kill "$UI" 2>/dev/null
	rm -f "$STATUS"
}
trap cleanup EXIT

if command -v reglinux-progress >/dev/null 2>&1; then
	reglinux-progress "$STATUS" "Installing PortMaster" &
	UI=$!
fi

# bytes a URL will send (0 when the server does not say)
remote_size() {
	curl -sIL --connect-timeout 10 --max-time 20 "$1" 2>/dev/null | tr -d '\r' |
		awk 'tolower($1) == "content-length:" { n = $2 } END { print n + 0 }'
}

file_size() {
	stat -c %s "$1" 2>/dev/null || echo 0
}

say - "Checking what to download" ""

# The downloads this install will do: sidecars missing or outdated, then
# PortMaster's installer.
declare -A SIZE LABEL
STEPS=""
pm_status="$("$PM" status 2>/dev/null)"
for a in $ARCHS; do
	case "$(echo "$pm_status" | sed -n "s/^sidecar_$a=//p")" in
	missing|outdated)
		STEPS="$STEPS sidecar-$a"
		LABEL[sidecar-$a]="Downloading glibc components ($a)"
		SIZE[sidecar-$a]=$(remote_size "$SIDECAR_URL/glibc-$a.squashfs")
		;;
	esac
done
STEPS="$STEPS portmaster"
LABEL[portmaster]="Downloading PortMaster"
SIZE[portmaster]=$(remote_size "$PM_RELEASE_URL/Install.PortMaster.sh")

total=0
for s in $STEPS; do
	total=$((total + SIZE[$s]))
done

log_start=$(file_size "$LOG")

"$PM" install > /dev/null 2>&1 &
INSTALL=$!

step=""
done_bytes=0
while kill -0 "$INSTALL" 2>/dev/null; do
	# the step: the last line of this run's log that starts one
	line="$(tail -c +$((log_start + 1)) "$LOG" 2>/dev/null |
		grep -E 'Downloading the .* glibc sidecar|Downloading PortMaster|Installing PortMaster' | tail -n 1)"
	case "$line" in
	*"Downloading the "*" glibc sidecar"*)
		a="${line#*Downloading the }"
		new="sidecar-${a%% glibc sidecar*}"
		;;
	*"Downloading PortMaster"*) new=portmaster ;;
	*"Installing PortMaster"*) new=install ;;
	*) new="" ;;
	esac
	# a step left behind is fully downloaded
	if [ "$new" != "$step" ]; then
		[ -n "$step" ] && done_bytes=$((done_bytes + ${SIZE[$step]:-0}))
		step="$new"
	fi

	# bytes of the current step: the .part file while it downloads, then the
	# whole file once renamed (it is checked and moved before the next step)
	part=0
	case "$step" in
	sidecar-*)
		f="$GLIBC_DIR/.download/glibc-${step#sidecar-}.squashfs"
		if [ -f "$f.part" ]; then
			part=$(file_size "$f.part")
		elif [ -f "$f" ]; then
			part=${SIZE[$step]:-0}
		fi
		;;
	portmaster)
		for f in "$CACHE_DIR"/portmaster.*/Install.PortMaster.sh.part \
			"$CACHE_DIR"/portmaster.*/Install.PortMaster.sh; do
			[ -f "$f" ] || continue
			case "$f" in
			*.part) part=$(file_size "$f") ;;
			*) part=${SIZE[$step]:-0} ;;
			esac
		done
		;;
	esac

	case "$step" in
	"")
		say - "Preparing" ""
		;;
	install)
		say - "Unpacking PortMaster" "This takes a moment"
		;;
	*)
		got=$((done_bytes + part))
		mb="$((got / 1048576)) MB"
		if [ "$total" -gt 0 ]; then
			pct=$((got * 100 / total))
			[ "$pct" -gt 99 ] && pct=99
			say "$pct" "${LABEL[$step]}" "$mb / $((total / 1048576)) MB"
		else
			say - "${LABEL[$step]}" "$mb"
		fi
		;;
	esac
	sleep 1
done

wait "$INSTALL"
rc=$?

if [ "$rc" -eq 0 ]; then
	say done "PortMaster installed" "It is in Ports now"
else
	reason="$(tail -c +$((log_start + 1)) "$LOG" 2>/dev/null | grep 'error: ' | tail -n 1)"
	reason="${reason#*error: }"
	# short words for the screen; the log keeps the whole message
	case "$reason" in
	"cannot download"*) reason="Download failed. Check the network and try again." ;;
	*damaged*) reason="A download was damaged. Try again." ;;
	"no "*" in "*) reason="This image has no download address for PortMaster." ;;
	"") reason="The installation failed." ;;
	*) [ ${#reason} -gt 100 ] && reason="${reason:0:97}..." ;;
	esac
	say fail "$reason" "Details: /userdata/system/logs/reglinux-portmaster.log"
fi

# reglinux-progress closes by itself (2 s after done, on a button or 60 s after fail)
if [ -n "$UI" ]; then
	wait "$UI"
	UI=""
fi
exit "$rc"
