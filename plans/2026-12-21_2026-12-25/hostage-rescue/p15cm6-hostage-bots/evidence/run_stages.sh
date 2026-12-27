#!/bin/sh
# usage: run_stages.sh <map> <log-out> [max-minutes] : st_stages.cfg on a listen server (the host god and unseen); stops when the return stage reported and every shot was taken (or after max-minutes)
WT=$(cd "$(dirname "$0")/../../../../.." && pwd)
map=$1; out=$(cd "$(dirname "$2")" && pwd)/$(basename "$2"); max=${3:-30}
cp "$(dirname "$0")/st_stages.cfg" "$WT/dist/x64/tactical-force/st_stages.cfg"
rm -f "$WT/dist/x64/engine.log"
rm -rf "$WT/dist/x64/tactical-force/scrshots" "$WT/dist/x64/tactical-force/scrshot"
mkdir -p "$WT/.tools/loadout"
cd "$WT"
TF_WINDOW_SIZE=${TF_WINDOW_SIZE:-1280x720} TF_EXPECT_KIND=test TF_LOADOUT_DIR="$(cygpath -w "$WT/.tools/loadout")" TF_NO_MOUSE=1 scripts/run.bat x64 +map $map +maxplayers 12 +exec st_stages.cfg > "$out.run" 2>&1 &
start=$(date +%s)
while true; do
  sleep 10
  L="$WT/dist/x64/engine.log"
  if grep -a -q "stage=arm-return .* \(ok\|FAIL\)" "$L" 2>/dev/null && [ "$(grep -a -c 'TFBOTHTEST shot kind=' "$L")" -ge 5 ]; then break; fi
  [ $(( $(date +%s) - start )) -gt $(( max * 60 )) ] && break
  tasklist 2>/dev/null | grep -qi xash3d || break
done
sleep 3
for pid in $(wmic process where "name='xash3d.exe'" get ProcessId,ExecutablePath 2>/dev/null | tr -d '\r' | grep -i "agent-a51e33d6cf45fb03a" | awk '{print $NF}'); do taskkill //PID $pid //F > /dev/null 2>&1; done
sleep 2
cp "$WT/dist/x64/engine.log" "$out"
mkdir -p "$out.shots"
cp -r "$WT"/dist/x64/tactical-force/scrshots/* "$out.shots/" 2>/dev/null
cp -r "$WT"/dist/x64/tactical-force/*.bmp "$out.shots/" 2>/dev/null
cp -r "$WT"/dist/x64/tactical-force/*.png "$out.shots/" 2>/dev/null
