#!/bin/sh
# usage: run_rounds.sh <map> <rounds> <log-out> : a listen server (host killed every round, 10 bots), stops after <rounds> TFROUND end lines
here=$(cd "$(dirname "$0")" && pwd)
WT=$(cd "$here/../../../../.." && pwd)
map=$1; n=$2; out=$(cd "$(dirname "$3")" && pwd)/$(basename "$3")
cfg=${4:-st_rounds.cfg}
cp "$here/$cfg" "$WT/dist/x64/tactical-force/st_rounds.cfg"
rm -f "$WT/dist/x64/engine.log"
mkdir -p "$WT/.tools/loadout"
cd "$WT"
TF_WINDOW_SIZE=${TF_WINDOW_SIZE:-800x450} TF_EXPECT_KIND=test TF_LOADOUT_DIR="$(cygpath -w "$WT/.tools/loadout")" TF_NO_MOUSE=1 scripts/run.bat x64 +map $map +maxplayers 12 +exec st_rounds.cfg > "$here/run-rounds-$map.out" 2>&1 &
while true; do
  sleep 10
  c=$(grep -a -c "TFROUND end" "$WT/dist/x64/engine.log" 2>/dev/null)
  [ "${c:-0}" -ge "$n" ] && break
  tasklist 2>/dev/null | grep -qi xash3d || break
done
sleep 2
wmic process where "name='xash3d.exe'" get ProcessId,ExecutablePath 2>/dev/null | tr -d '\r' | grep -i "$(echo $WT | sed 's|/|\\|g' | cut -c2-)" >/dev/null
for pid in $(wmic process where "name='xash3d.exe'" get ProcessId,ExecutablePath 2>/dev/null | tr -d '\r' | grep -i "agent-a51e33d6cf45fb03a" | awk '{print $NF}'); do taskkill //PID $pid //F > /dev/null 2>&1; done
sleep 2
cp "$WT/dist/x64/engine.log" "$out"
