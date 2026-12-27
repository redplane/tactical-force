#!/bin/sh
# usage: run_cfg.sh <map> <tag> <port> <cfg file in this folder> <seconds> <log-out>   one instance, a scripted cfg, stops after <seconds>
here=$(cd "$(dirname "$0")" && pwd)
WT0=$(cd "$here/../../../../.." && pwd); WT=$WT0; [ "$TF_FIX" = 1 ] && WT=$WT0/.tools/fix; [ "$TF_FIX" = 4 ] && WT=$WT0/.tools/fix4; [ "$TF_FIX" = 5 ] && WT=$WT0/.tools/fix5
map=$1; tag=$2; port=$3; cfg=$4; secs=$5; out=$(cd "$(dirname "$6")" && pwd)/$(basename "$6")
cp "$here/$cfg" "$WT/dist/x64/tactical-force/$cfg"
inst="$WT/.tools/instance/$tag"
rm -f "$inst/engine.log"
mkdir -p "$WT/.tools/loadout"
cd "$WT"
TF_INSTANCE=$tag TF_INSTANCE_PORT=$port TF_WINDOW_SIZE=${TF_WINDOW_SIZE:-800x450} TF_EXPECT_KIND=${TF_EXPECT_KIND:-test} TF_LOADOUT_DIR="$(cygpath -w "$WT/.tools/loadout")" TF_NO_MOUSE=1 scripts/run.bat x64 +map $map +maxplayers 12 +exec $cfg > "$here/run-$tag.out" 2>&1 &
sleep $secs
for pid in $(wmic process where "name='xash3d.exe'" get ProcessId,ExecutablePath 2>/dev/null | tr -d '\r' | grep -i -F "$(cygpath -w "$inst")" | awk '{print $NF}'); do taskkill //PID $pid //F > /dev/null 2>&1; done
sleep 2
cp "$inst/engine.log" "$out"
