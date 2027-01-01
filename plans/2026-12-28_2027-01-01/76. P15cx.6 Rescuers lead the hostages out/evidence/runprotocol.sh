#!/bin/bash
# P15cx.6 protocol: per map a BEFORE run (tf_dev_rescue_old 1) and an AFTER run, 3 complete rounds of a real 5 v 5 each (the host a team-less spectator, 5:00 clock); then Ghost on cs_italy
cd /d/big-projects/hl-p15cx2
for m in "$@"; do
  MAXWALL=1500 python .tools/scratch2/rundrv.py $m p15cx6_nat 3 after_$m.log > .tools/runs6/after_$m.drv 2>&1
  MAXWALL=1500 python .tools/scratch2/rundrv.py $m p15cx6_before 3 before_$m.log > .tools/runs6/before_$m.drv 2>&1
done
echo alldone > .tools/runs6/protocol.flag
