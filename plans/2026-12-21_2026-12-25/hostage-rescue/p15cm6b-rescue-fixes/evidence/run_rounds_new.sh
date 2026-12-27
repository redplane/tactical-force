#!/bin/sh
# usage: run_rounds.sh <map> <rounds> <roundtime-minutes> <tag> <port> <log-out> [extra cfg lines file]
# One listen server instance (TF_INSTANCE=<tag>, its own engine.log and port), 10 bots, host a Rebel killed every 12 s (as P15cm.6), the round clock set by mp_roundtime.
# Stops after <rounds> "TFROUND end" lines (round 1 is a short warm-up with 1 player: the stats script skips rounds that start with fewer than 10 players).
here=$(cd "$(dirname "$0")" && pwd)
WT0=$(cd "$here/../../../../.." && pwd); WT=$WT0; [ "$TF_FIX" = 1 ] && WT=$WT0/.tools/fix; [ "$TF_FIX" = 4 ] && WT=$WT0/.tools/fix4; [ "$TF_FIX" = 5 ] && WT=$WT0/.tools/fix5
map=$1; n=$2; rt=$3; tag=$4; port=$5; out=$(cd "$(dirname "$6")" && pwd)/$(basename "$6")
cfg=st_r_$tag.cfg
src="$WT0/plans/2026-12-21_2026-12-25/hostage-rescue/p15cm6-hostage-bots/evidence/st_rounds.cfg"
sed "s/^tf_rounds_target 60/tf_rounds_target 60\nmp_roundtime $rt/" "$src" > "$WT/dist/x64/tactical-force/$cfg"
inst="$WT/.tools/instance/$tag"
rm -f "$inst/engine.log"
mkdir -p "$WT/.tools/loadout"
cd "$WT"
TF_INSTANCE=$tag TF_INSTANCE_PORT=$port TF_WINDOW_SIZE=640x360 TF_EXPECT_KIND=test TF_LOADOUT_DIR="$(cygpath -w "$WT/.tools/loadout")" TF_NO_MOUSE=1 scripts/run.bat x64 +map $map +maxplayers 12 +exec $cfg > "$here/run-$tag.out" 2>&1 &
sleep 20
while true; do
  sleep 10
  c=$(grep -a -c "TFROUND end" "$inst/engine.log" 2>/dev/null)
  [ "${c:-0}" -ge "$n" ] && break
  tasklist 2>/dev/null | grep -qi xash3d || break
done
sleep 1
win=$(echo "$inst" | sed 's|/|\|g' | cut -c2-)
for pid in $(wmic process where "name='xash3d.exe'" get ProcessId,ExecutablePath 2>/dev/null | tr -d '\r' | grep -i -F "$(cygpath -w "$inst")" | awk '{print $NF}'); do taskkill //PID $pid //F > /dev/null 2>&1; done
sleep 2
cp "$inst/engine.log" "$out"
