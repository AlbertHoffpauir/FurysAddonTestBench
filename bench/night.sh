#!/bin/sh
# night.sh [folder]: everything the bench can do, one line per run, and every error and failed check below it.
# A login in all 7 languages, every settings control in all 7, every window (fresh and, with BENCH_SAVED set, with
# saved data), guild, bag, mail and guild history journeys, and the fights. About 30 minutes. The summary is <folder>/summary.txt; exit code 1 when anything failed.
HERE="$(cd "$(dirname "$0")" && pwd)"
[ -f "$HERE/local.sh" ] && . "$HERE/local.sh"
OUT="${1:-/tmp/bench-night}"
ALL="${BENCH_ALL:-$HERE/all.sh}"      # another script with the same arguments can name a different set of addons
LUA="$HERE/bin/lua"
mkdir -p "$OUT"
SUM="$OUT/summary.txt"
: > "$SUM"
bad=0
line() {    # line <name> <report>: the counts, then what a person must read
    name="$1"; report="$2"
    if [ ! -f "$report" ]; then printf '%-34s %s\n' "$name" "NO REPORT (the run itself broke)" >> "$SUM"; bad=1; return; fi
    counts="$("$LUA" "$HERE/play/show.lua" "$report" 1 2>/dev/null | head -1)"
    checks="$("$LUA" "$HERE/play/fights/result.lua" "$report" 2>/dev/null | tail -1)"
    printf '%-34s %s | %s\n' "$name" "$checks" "$counts" >> "$SUM"
    "$LUA" "$HERE/play/fights/result.lua" "$report" 2>/dev/null | grep -E "^(FAIL|ERROR)" | cut -c1-400 | sed 's/^/    /' >> "$SUM"
    case "$counts" in *error=*|*fail=*) bad=1 ;; esac
}
SAVED="$BENCH_SAVED"
for lang in en de fr es ru jp zh; do
    BENCH_SAVED= "$ALL" "$OUT/login-$lang.lua" "$lang" > "$OUT/login-$lang.out" 2>&1
    line "login $lang" "$OUT/login-$lang.lua"
    BENCH_SAVED= BENCH_SCRIPT=play/settings_click.lua "$ALL" "$OUT/settings-$lang.lua" "$lang" > "$OUT/settings-$lang.out" 2>&1
    line "settings $lang" "$OUT/settings-$lang.lua"
done
BENCH_SAVED= BENCH_PLAN="bags=0" BENCH_SCRIPT=play/windows.lua "$ALL" "$OUT/windows.lua" en > "$OUT/windows.out" 2>&1
line "windows, fresh install, no items" "$OUT/windows.lua"
BENCH_SAVED= BENCH_SCRIPT=play/guild_member_leaves.lua "$ALL" "$OUT/guild-leaves.lua" en > "$OUT/guild-leaves.out" 2>&1
line "guild: officer leaves, returns" "$OUT/guild-leaves.lua"
BENCH_SAVED= BENCH_SCRIPT=play/bags_find.lua "$ALL" "$OUT/bags-find.lua" en > "$OUT/bags-find.out" 2>&1
line "bags: search finds the counts" "$OUT/bags-find.lua"
BENCH_SAVED= BENCH_SCRIPT=play/qol_cod_split.lua "$ALL" "$OUT/cod-split.lua" en > "$OUT/cod-split.out" 2>&1
line "mail: COD tip split adds up" "$OUT/cod-split.lua"
BENCH_SAVED= BENCH_SCRIPT=play/mail_send.lua "$ALL" "$OUT/mail-send.lua" en > "$OUT/mail-send.out" 2>&1
line "mail: send with COD, inbox" "$OUT/mail-send.lua"
rm -rf "$OUT/history-saved"; mkdir -p "$OUT/history-saved"   # three logins of one player: setup, read, read again after a reload
for part in setup read again; do
    [ "$part" = setup ] && keep= || keep="$OUT/history-saved"
    BENCH_SAVED="$keep" BENCH_PLAN="part=$part keep=$OUT/history-saved" BENCH_SCRIPT=play/guild_history.lua "$ALL" "$OUT/history-$part.lua" en > "$OUT/history-$part.out" 2>&1
    line "guild history: $part" "$OUT/history-$part.lua"
done
rm -rf "$OUT/trader-saved"; mkdir -p "$OUT/trader-saved"
for part in setup read; do
    [ "$part" = setup ] && keep= || keep="$OUT/trader-saved"
    BENCH_SAVED="$keep" BENCH_PLAN="part=$part keep=$OUT/trader-saved" BENCH_SCRIPT=play/guild_trader_week.lua "$ALL" "$OUT/trader-$part.lua" en > "$OUT/trader-$part.out" 2>&1
    line "guild trader week: $part" "$OUT/trader-$part.lua"
done
if [ -n "$SAVED" ]; then
    export BENCH_SAVED="$SAVED"
    "$ALL" "$OUT/login-saved.lua" en > "$OUT/login-saved.out" 2>&1
    line "login, saved data" "$OUT/login-saved.lua"
    BENCH_SCRIPT=play/settings_click.lua "$ALL" "$OUT/settings-saved.lua" en > "$OUT/settings-saved.out" 2>&1
    line "settings, saved data" "$OUT/settings-saved.lua"
    BENCH_SCRIPT=play/windows.lua "$ALL" "$OUT/windows-saved.lua" en > "$OUT/windows-saved.out" 2>&1
    line "windows, saved data" "$OUT/windows-saved.lua"
    BENCH_SAVED=
fi
echo "fights:" >> "$SUM"
BENCH_OUT="$OUT/fights" "$HERE/play/fights/all.sh" >> "$SUM" 2>&1 || bad=1
cat "$SUM"
exit $bad
