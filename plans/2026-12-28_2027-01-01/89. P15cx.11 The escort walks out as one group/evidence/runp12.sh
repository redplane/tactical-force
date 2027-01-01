#!/bin/bash
cd /d/big-projects/hl-p15cx2
for m in cs_italy cs_italy_cz cs_office; do
  MAXWALL=2000 python .tools/scratch2/rundrv.py $m p15cx12_nat 4 p12_def_$m.log > .tools/runs6/p12_def_$m.drv 2>&1
done
echo alldone > .tools/runs6/p12.flag
