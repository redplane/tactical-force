#!/bin/sh
# usage: shoot_variant.sh <cfg> <dll before|after> <tag> [map]; runs the cfg and files the screenshots as shots/<tag>_<n>-<name>.png
EV=$(cd "$(dirname "$0")" && pwd)
WT=/d/big-projects/hl/.claude/worktrees/p15bu1
cfg=$1; dll=$2; tag=$3; map=${4:-de_dust2_cz}
cp $WT/.tools/dlls/client_$dll.dll $WT/dist/x64/tactical-force/bin/client_amd64.dll
rm -rf $WT/dist/x64/tactical-force/scrshots; mkdir -p $WT/dist/x64/tactical-force/scrshots
timeout 600 sh $EV/run_evidence.sh $cfg $EV/log-$tag.txt +map $map >/dev/null 2>&1
mkdir -p $EV/shots
names=$(grep '^===SHOT' $EV/log-$tag.txt | sed 's/^===SHOT *//; s/ *$//')
i=0
for n in $names; do
  f=$(ls $WT/dist/x64/tactical-force/scrshots/*.png | sed -n "$((i+1))p")
  [ -n "$f" ] && cp "$f" $EV/shots/${tag}_$n.png
  i=$((i+1))
done
ls $EV/shots | grep "^$tag" | wc -l
