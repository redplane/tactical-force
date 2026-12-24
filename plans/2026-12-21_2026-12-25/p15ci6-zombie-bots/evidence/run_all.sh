#!/bin/bash
# runs a, b, c, d one after the other and keeps the engine logs of each next to the scripts
cd /d/big-projects/hl-p15ci7
E=plans/2026-12-21_2026-12-25/p15ci6-zombie-bots/evidence
for r in a b c d; do
  bash $E/run_ci6$r.sh > .tools/run$r.out 2>&1
  mkdir -p $E/raw
  cp .tools/runs/ci6-$r/host.log $E/raw/run-$r-host.log 2>/dev/null
  cp .tools/runs/ci6-$r/notes.txt $E/raw/run-$r-notes.txt 2>/dev/null
  cp .tools/runs/ci6-$r/shots_before.txt .tools/runs/ci6-$r/shots_after.txt $E/raw/ 2>/dev/null
  diff .tools/runs/ci6-$r/shots_before.txt .tools/runs/ci6-$r/shots_after.txt | grep '^>' | sed 's/^> //' > $E/raw/run-$r-shots.txt
done
echo ALL-DONE > .tools/run_all.done
