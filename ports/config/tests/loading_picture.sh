#!/bin/bash
# loading_picture.sh - what a core shows while its program starts (ports/launcher/pinedrad.sh, blank_screen): Pinedra's
# logo, or black where a start animation follows. The function is taken out of the daemon's file and run with a python3
# made up here, which writes no memory and notes the picture it was given. Status 0 when every case does what is expected.
set -u
D=$(cd "$(dirname "$0")/../../launcher" && pwd)
eval "$(sed -n '/^blank_screen() {/,/^}$/p' "$D/pinedrad.sh")"
declare -F blank_screen > /dev/null || { echo "blank_screen: not found in pinedrad.sh"; exit 1; }
PND=$(mktemp -d "${TMPDIR:-/tmp}/loading.XXXXXX")
trap 'rm -rf "$PND"' EXIT
mkdir "$PND/settings"
log() { echo "log: $*"; }
python3() { given=$3; }
fail=0
is() {          # is WHAT EXPECTED LINE [all.cfg's text]
    rm -f "$PND/settings/all.cfg"; [ $# -lt 4 ] || printf "$4" > "$PND/settings/all.cfg"
    given=none; blank_screen "$3"
    if [ "$given" = "$2" ]; then echo "ok    $1"; else echo "FAIL  $1: \"$given\", expected \"$2\""; fail=1; fi
}
L=$PND/loading.bgra.gz Q='p_Quake|quake|run' C='Pinedra Collection|config|run' A='p_SPEC VR2 picture|vr2core|adjust'
is "a game, no settings: black" "" "$Q"
is "a game, start animation on: black" "" "$Q" 'splash=1\noverlay=0\n'
is "a game, start animation off: the logo" "$L" "$Q" 'overlay=0\nsplash=0\ntv_game=1\n'
is "off in a file with Windows line ends: the logo" "$L" "$Q" 'splash=0\r\noverlay=0\r\n'
is "two lines: the last one counts" "" "$Q" 'splash=0\nsplash=1\n'
is "a program of cores.d, start animation on: black" "" 'Mine|-|/media/fat/mine' 'splash=1\n'
is "Pinedra Collection, which plays none: the logo" "$L" "$C" 'splash=1\n'
is "a core's adjust program, which plays none: the logo" "$L" "$A" 'splash=1\n'
grep -q '^    blank_screen "\$line"$' "$D/pinedrad.sh" && echo "ok    the start names its line" || { echo "FAIL  the start does not call blank_screen with its line"; fail=1; }
exit $fail
