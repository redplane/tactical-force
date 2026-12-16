#!/bin/sh
EV=$(cd "$(dirname "$0")" && pwd)
WT=/d/big-projects/hl/.claude/worktrees/p15bu1
cfg=$1; tag=$2
cp $WT/.tools/dlls/client_after.dll $WT/dist/x64/tactical-force/bin/client_amd64.dll
rm -rf $WT/dist/x64/tactical-force/scrshots; mkdir -p $WT/dist/x64/tactical-force/scrshots
timeout 600 sh $EV/run_evidence.sh $cfg $EV/log-$tag.txt +maxplayers 4 +map de_dust2_cz >/dev/null 2>&1
mkdir -p $EV/shots
i=0
for n in $(grep '^===SHOT' $EV/log-$tag.txt | sed 's/^===SHOT *//; s/ *$//'); do
  f=$(ls $WT/dist/x64/tactical-force/scrshots/*.png | sed -n "$((i+1))p"); [ -n "$f" ] && cp "$f" $EV/shots/${tag}_$n.png; i=$((i+1))
done
