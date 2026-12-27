#!/bin/sh
# usage: run_sp.sh <map> <tag> <port> <seconds> <log-out>   a single-player run (no +maxplayers: maxplayers 1), the game as installed in this worktree's dist (kind from BUILD_KIND.txt), then the engine.log copied
here=$(cd "$(dirname "$0")" && pwd)
WT=$(cd "$here/../../../../.." && pwd)
map=$1; tag=$2; port=$3; secs=$4; out=$(cd "$(dirname "$5")" && pwd)/$(basename "$5")
inst="$WT/.tools/instance/$tag"
rm -f "$inst/engine.log"
mkdir -p "$WT/.tools/loadout"
cd "$WT"
TF_INSTANCE=$tag TF_INSTANCE_PORT=$port TF_WINDOW_SIZE=${TF_WINDOW_SIZE:-800x450} TF_EXPECT_KIND=${TF_EXPECT_KIND:-test} TF_LOADOUT_DIR="$(cygpath -w "$WT/.tools/loadout")" TF_NO_MOUSE=1 scripts/run.bat x64 +map $map > "$here/run-$tag.out" 2>&1 &
sleep $secs
for pid in $(wmic process where "name='xash3d.exe'" get ProcessId,ExecutablePath 2>/dev/null | tr -d '\r' | grep -i -F "$(cygpath -w "$inst")" | awk '{print $NF}'); do taskkill //PID $pid //F > /dev/null 2>&1; done
sleep 2
cp "$inst/engine.log" "$out"
