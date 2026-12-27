#!/bin/sh
# usage: run_evidence.sh <cfg> <log-out> [engine args...]; runs THIS worktree's dist (test build unless KIND=game) with a scratch loadout dir, no mouse capture, no focus steal
WT=$(cd "$(dirname "$0")/../../../../.." && pwd)
cfg=$1; out=$(cd "$(dirname "$2")" && pwd)/$(basename "$2"); shift 2
mkdir -p "$WT/.tools/loadout"
cp "$(dirname "$0")/$cfg" "$WT/dist/x64/tactical-force/$cfg"
rm -f "$WT/dist/x64/engine.log"
cd "$WT" && TF_EXPECT_KIND=${KIND:-test} TF_LOADOUT_DIR="$(cygpath -w "$WT/.tools/loadout")" TF_NO_MOUSE=1 scripts/run.bat x64 "$@" +exec $cfg
cp "$WT/dist/x64/engine.log" "$out"
