#!/bin/bash
cd /d/big-projects/hl-p15cx2
for m in cs_italy cs_italy_cz cs_office; do
  MAXWALL=1500 python .tools/scratch2/rundrv.py $m p15cx6_nat 3 p11_after_$m.log > .tools/runs6/p11_after_$m.drv 2>&1
  MAXWALL=1500 python .tools/scratch2/rundrv.py $m p15cx11_before 3 p11_before_$m.log > .tools/runs6/p11_before_$m.drv 2>&1
done
MAXWALL=1500 python .tools/scratch2/rundrv.py cs_italy p15cx6_nat 3 p11_ghost_cs_italy.log +tf_mode ghost > .tools/runs6/p11_ghost.drv 2>&1
echo alldone > .tools/runs6/p11.flag
