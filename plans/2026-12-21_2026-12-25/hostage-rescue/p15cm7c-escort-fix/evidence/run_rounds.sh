#!/bin/sh
# usage: run_rounds.sh <tree> <map> <rounds> <roundtime-minutes or -> <tag> <port> <log-out> [cfg file in this folder]
# <tree>: "main" = this worktree's dist, otherwise a folder under .tools (for example "before": .tools/before holds a copy of dist and scripts).
# One listen server instance (TF_INSTANCE=<tag>, its own engine.log and port), 10 bots (5 v 5), the host a Rebel killed every 12 s (st_rounds.cfg, as P15cm.6 / 6b).
# The round clock: <roundtime> sets mp_roundtime (minutes, a test setting); "-" leaves the product default (H45: 5:00 for hostage rescue, 2:30 for bomb defuse).
# Stops after <rounds> "TFROUND end" lines (round 1 is a short warm-up with 1 player: the stats script skips rounds that start with fewer than 10 players).
here=$(cd "$(dirname "$0")" && pwd)
WT0=$(cd "$here/../../../../.." && pwd)
tree=$1; map=$2; n=$3; rt=$4; tag=$5; port=$6; out=$(cd "$(dirname "$7")" && pwd)/$(basename "$7"); cfgsrc=${8:-st_rounds.cfg}
if [ "$tree" = main ]; then WT=$WT0; else WT=$WT0/.tools/$tree; fi
cfg=st_r_$tag.cfg
if [ "$rt" = "-" ]; then
  cp "$here/$cfgsrc" "$WT/dist/x64/tactical-force/$cfg"
else
  sed "s/^tf_rounds_target 60/tf_rounds_target 60\nmp_roundtime $rt/" "$here/$cfgsrc" > "$WT/dist/x64/tactical-force/$cfg"
fi
inst="$WT/.tools/instance/$tag"
rm -f "$inst/engine.log"
mkdir -p "$WT0/.tools/loadout"
cd "$WT"
TF_INSTANCE=$tag TF_INSTANCE_PORT=$port TF_WINDOW_SIZE=${TF_WINDOW_SIZE:-640x360} TF_EXPECT_KIND=test TF_LOADOUT_DIR="$(cygpath -w "$WT0/.tools/loadout")" TF_NO_MOUSE=1 scripts/run.bat x64 +map $map +maxplayers 12 +exec $cfg > "$here/run-$tag.out" 2>&1 &
sleep 20
while true; do
  sleep 10
  c=$(grep -a -c "TFROUND end" "$inst/engine.log" 2>/dev/null)
  [ "${c:-0}" -ge "$n" ] && break
  tasklist 2>/dev/null | grep -qi xash3d || break
done
sleep 1
for pid in $(wmic process where "name='xash3d.exe'" get ProcessId,ExecutablePath 2>/dev/null | tr -d '\r' | grep -i -F "$(cygpath -w "$inst")" | awk '{print $NF}'); do taskkill //PID $pid //F > /dev/null 2>&1; done
sleep 2
cp "$inst/engine.log" "$out"
