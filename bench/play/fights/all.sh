#!/bin/sh
# Runs every fight journey and prints one line each. More arguments go to run.py (old=<folder of older addon versions>).
HERE="$(cd "$(dirname "$0")" && pwd)"
[ -f "$HERE/../../local.sh" ] && . "$HERE/../../local.sh"
OUT="${BENCH_OUT:-/tmp/bench-fights}"
mkdir -p "$OUT"
run() {
    name="$1"; shift
    python3 "$HERE/run.py" "$HERE/$name.lua" "$OUT/$name$1.lua" "$@" > "$OUT/$name$1.out" 2>&1
    printf '%-34s %s\n' "$name $1" "$("$HERE/../../bin/lua" "$HERE/result.lua" "$OUT/$name$1.lua" 2>&1 | tail -1)"
    "$HERE/../../bin/lua" "$HERE/result.lua" "$OUT/$name$1.lua" 2>/dev/null | grep -E "^(FAIL|ERROR|LOOK|MISUSE)" | sed 's/^/    /'
}
run shield_blocks "$@"
run two_bosses "$@"
run healer_shields "$@"
for role in tank healer dps; do run boss_dies_adds_left role=$role "$@"; done
run crux "$@"
run crux order=late "$@"
run crux order=before "$@"
# These two failed when they were written (LibFury 2026.12.27.04, DPS Toolset 2026.12.27.02), and the addon is the reason:
# order=same (a PROBE: does the game ever do it?) and boxes=off (a kept fight without a box on says nothing about charges).
run crux order=same "$@"
run crux boxes=off "$@"
