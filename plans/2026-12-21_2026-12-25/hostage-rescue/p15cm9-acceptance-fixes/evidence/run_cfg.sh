#!/bin/sh
# usage: run_cfg.sh <map> <tag> <port> <cfg in this folder> <seconds> <log-out> [extra engine args...]
# one listen server instance of THIS worktree's dist (TF_INSTANCE=<tag>: own engine.log, scrshots and port), scratch TF_LOADOUT_DIR, no mouse capture; the script ends the run itself with quit,
# <seconds> is the safety limit (the instance is killed then). KIND=game runs the real build.
here=$(cd "$(dirname "$0")" && pwd)
WT=$(cd "$here/../../../../.." && pwd)
map=$1; tag=$2; port=$3; cfg=$4; secs=$5; out=$(cd "$(dirname "$6")" && pwd)/$(basename "$6"); shift 6
cp "$here"/clip_hdr.cfg "$WT/dist/x64/tactical-force/" 2>/dev/null; cp "$here"/st_create*.cfg "$WT/dist/x64/tactical-force/" 2>/dev/null; cp "$here/hdr.cfg" "$WT/dist/x64/tactical-force/hdr.cfg"
cp "$here/$cfg" "$WT/dist/x64/tactical-force/$cfg"
inst="$WT/.tools/instance/$tag"
rm -f "$inst/engine.log"
mkdir -p "$WT/.tools/loadout-$tag"; [ -f "$here/loadouts.json" ] && [ -z "$NOPROFILE" ] && cp "$here/loadouts.json" "$WT/.tools/loadout-$tag/loadouts.json"
cd "$WT"; MAPARG="+map $map"; [ "$map" = "-" ] && MAPARG=""; MAXARG="+maxplayers 12"; [ -n "$SP" ] && MAXARG=""
TF_INSTANCE=$tag TF_INSTANCE_PORT=$port TF_WINDOW_SIZE=${TF_WINDOW_SIZE:-1600x900} TF_EXPECT_KIND=${KIND:-test} TF_LOADOUT_DIR="$(cygpath -w "$WT/.tools/loadout-$tag")" TF_NO_MOUSE=1 scripts/run.bat x64 $PRE $MAPARG $MAXARG "$@" +exec $cfg > "$here/run-$tag.out" 2>&1 &
i=0
while [ $i -lt $secs ]; do
  sleep 5; i=$((i+5))
  tasklist 2>/dev/null | grep -qi xash3d || break
  grep -a -q "===DONE" "$inst/engine.log" 2>/dev/null && { sleep 5; break; }
done
for pid in $(wmic process where "name='xash3d.exe'" get ProcessId,ExecutablePath 2>/dev/null | tr -d '\r' | grep -i -F "$(cygpath -w "$inst")" | awk '{print $NF}'); do taskkill //PID $pid //F > /dev/null 2>&1; done
sleep 2
cp "$inst/engine.log" "$out"
