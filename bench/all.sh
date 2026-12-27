#!/bin/sh
# all.sh <report> [language]: the real libraries and every Fury addon, in the game's load order.
# BENCH_MORE = more addon folders to load with them.
# BENCH_LIBS = the folder that holds the libraries (a copy of the game's AddOns folder will do).
# BENCH_FURY = the folder that holds the clones of Fury's addon repositories.
# local.sh beside this file, if there is one, sets them for this machine (it is not in the repository).
[ -f "$(dirname "$0")/local.sh" ] && . "$(dirname "$0")/local.sh"
L="${BENCH_LIBS:?set BENCH_LIBS to the folder with the libraries}"
H="${BENCH_FURY:?set BENCH_FURY to the folder with the addon clones}"
exec python3 "$(dirname "$0")/game.py" "$1" "${2:-en}" $L/LibDebugLogger $L/LibAddonMenu-2.0 $L/LibAsync $L/LibCustomMenu $L/LibFoodDrinkBuff $L/LibGroupBroadcast $L/LibCombat $L/LibGroupCombatStats $L/LibHistoire \
  $H/libfury/LibFury $H/furyscommandcenter/FurysCommandCenter $H/furysguildtoolset/FurysGuildToolset $H/fury-s-quality-of-life/FurysQualityOfLife $H/fury-s-quality-of-life/FurysQualityOfLifeChecker \
  $H/furysarmorytoolset/FurysArmory $H/furystanktoolset/FurysTankTools $H/furyshealertoolset/FurysHealerToolset $H/furysdpstoolset/FurysDPSToolset $H/furysinventoryledger/FurysInventoryLedger \
  $H/furyscharactertracker/FurysCharacterTracker $H/furysaccountsync/FurysAccountSync $BENCH_MORE
