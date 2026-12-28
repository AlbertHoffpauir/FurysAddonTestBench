#!/bin/sh
# Runs every fight journey and prints one line each. More arguments go to run.py (old=<folder of older addon versions>).
HERE="$(cd "$(dirname "$0")" && pwd)"
[ -f "$HERE/../../local.sh" ] && . "$HERE/../../local.sh"
OUT="${BENCH_OUT:-/tmp/bench-fights}"
mkdir -p "$OUT"
bad=0
NOTE=""
run() {
    name="$1"; shift
    label="$name"
    for arg in "$@"; do case "$arg" in data=*|old=*) ;; *) label="$label $arg" ;; esac; done
    key="$(printf '%s' "$label" | tr -c 'A-Za-z0-9=' '_')"
    python3 "$HERE/run.py" "$HERE/$name.lua" "$OUT/$key.lua" "$@" > "$OUT/$key.out" 2>&1
    last="$("$HERE/../../bin/lua" "$HERE/result.lua" "$OUT/$key.lua" 2>&1 | tail -1)"
    printf '%-44s %s%s\n' "$label" "$last" "$NOTE"
    case "$last" in *"failed 0") ;; *) [ -z "$NOTE" ] && bad=1 ;; esac
    "$HERE/../../bin/lua" "$HERE/result.lua" "$OUT/$key.lua" 2>/dev/null | grep -E "^(FAIL|ERROR|LOOK|MISUSE)" | sed 's/^/    /'
}
run shield_blocks "$@"
run two_bosses "$@"
run healer_shields "$@"
run spell_power_cure "$@"
for role in tank healer dps; do run boss_dies_adds_left role=$role "$@"; done
run crux "$@"
run crux order=late "$@"
run crux order=before "$@"
run cast_stopped "$@"
run cast_stopped spend=1 "$@"
run opener "$@"
run opener crux=0 "$@"
run opener miss=1 "$@"
run charge "$@"
run whip "$@"
run whip order=before "$@"
run charge_cap "$@"
run dps_fired "$@"
# Group sharing takes two runs: the healer sends, then the tank reads what the healer sent.
share() {
    run share part=send sender=$1 reader=$2 data="$OUT/share-$1.lua"
    run share part=read sender=$1 reader=$2 data="$OUT/share-$1.lua"
    run share part=read sender=$1 reader=$2 again=1 data="$OUT/share-$1.lua"
}
share healer tank
share tank healer
share dps healer
share healer dps
# These two failed when they were written (LibFury 2026.12.27.04, DPS Toolset 2026.12.27.02), and the addon is the reason:
# order=same (a PROBE: does the game ever do it?) and boxes=off (a kept fight without a box on says nothing about charges).
NOTE="   (fails on purpose, see above)"
run crux order=same "$@"
run crux boxes=off "$@"
exit $bad
