#!/bin/bash
#
# AeroJudge DAC and amplifier control for PCB 3.61 on Raspberry Pi OS Trixie.
# Installed as /usr/local/sbin/aerojudge-audio-hardware, run by audio-hardware.service.
#
# GPIO8 enables the headphone amplifier. It stays low until the mixer has been
# read back at the startup volume, so nobody hears an unchecked level.

set -eu
export LC_ALL=C

if [[ $# != 1 || ( $1 != start && $1 != stop ) ]]; then
    printf 'Usage: %s start|stop\n' "$0" >&2
    exit 2
fi

drive() {
    local state
    /usr/bin/pinctrl set 8 op "$1" || return 1
    state=$(/usr/bin/pinctrl get 8) || return 1
    printf '%s\n' "$state"
    # pinctrl can show -- instead of dl/dh. Verify output mode and the level after |.
    local expected="^[[:space:]]*8:[[:space:]]+op[[:space:]]+[^|]*[|][[:space:]]+$2([[:space:]]|$)"
    [[ $state =~ $expected ]]
}

disable() {
    if ! drive dl lo; then
        printf 'ERROR: GPIO8 output low unverified. Keep the device out of use and inspect the board.\n' >&2
        return 1
    fi
}

if [[ $1 == stop ]]; then
    disable
    exit 0
fi

failed_start() {
    trap - EXIT
    trap '' HUP INT TERM
    printf 'ERROR: audio startup failed or was interrupted. Driving GPIO8 low.\n' >&2
    disable || exit 1
    exit 1
}
trap failed_start EXIT
trap 'exit 1' HUP INT TERM
disable

# Retry without end so a late DAC recovers without contest staff restarting the device.
while true; do
    for ((attempt=1; attempt<=30; attempt++)); do
        if /usr/bin/amixer -c sndrpihifiberry get Digital >/dev/null; then
            break 2
        fi
        printf 'Digital unavailable on probe %d/30\n' "$attempt" >&2
        if (( attempt < 30 )); then /usr/bin/sleep 3; fi
    done
    printf 'DAC unavailable after 30 probes. Next batch in 30 seconds.\n' >&2
    /usr/bin/sleep 30
done

/usr/bin/amixer -c sndrpihifiberry sset Digital 80% unmute
mixer=$(/usr/bin/amixer -c sndrpihifiberry get Digital)
printf '%s\n' "$mixer"
for channel in Left Right; do
    if ! /usr/bin/grep -Eq "^[[:space:]]*Front $channel: Playback [0-9]+ \[80%\].*\[on\]" <<< "$mixer"; then
        printf 'ERROR: Digital %s unverified at 80%% unmuted\n' "$channel" >&2
        exit 1
    fi
done

if ! drive dh hi; then
    printf 'ERROR: GPIO8 output high unverified\n' >&2
    exit 1
fi
trap - EXIT HUP INT TERM
