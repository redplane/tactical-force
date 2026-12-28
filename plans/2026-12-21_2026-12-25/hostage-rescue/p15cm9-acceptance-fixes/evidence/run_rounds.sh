#!/bin/sh
# usage: run_rounds.sh <map> <rounds> <tag> <port> <log-out> [extra engine args, e.g. +tf_mode ghost]
# One listen server instance of THIS worktree's dist (TF_INSTANCE=<tag>), 10 bots (5 v 5), the host a Rebel killed every 12 s (st_rounds.cfg, as P15cm.6 to 7d), the product clock (5:00), no staging.
# Stops after <rounds> "TFROUND end" lines (the first round is a short warm-up with 1 player).
here=$(cd "$(dirname "$0")" && pwd)
WT=$(cd "$here/../../../../.." && pwd)
map=$1; n=$2; tag=$3; port=$4; out=$(cd "$(dirname "$5")" && pwd)/$(basename "$5"); shift 5
cp "$here/st_rounds.cfg" "$WT/dist/x64/tactical-force/st_rounds.cfg"
inst="$WT/.tools/instance/$tag"
rm -f "$inst/engine.log"
mkdir -p "$WT/.tools/loadout-$tag"
cd "$WT"
TF_INSTANCE=$tag TF_INSTANCE_PORT=$port TF_WINDOW_SIZE=640x360 TF_EXPECT_KIND=test TF_LOADOUT_DIR="$(cygpath -w "$WT/.tools/loadout-$tag")" TF_NO_MOUSE=1 scripts/run.bat x64 $PRE +map $map +maxplayers 12 "$@" +exec st_rounds.cfg > "$here/run-$tag.out" 2>&1 &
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
