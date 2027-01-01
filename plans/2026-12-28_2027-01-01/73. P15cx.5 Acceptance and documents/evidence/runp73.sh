#!/bin/bash
cd /d/big-projects/hl-p15cx2
MAXWALL=1500 python .tools/scratch2/rundrv.py cs_italy p15cx6_nat 3 p73_def_cs_italy.log > .tools/runs6/p73_1.drv 2>&1
MAXWALL=1500 python .tools/scratch2/rundrv.py cs_italy_cz p15cx6_nat 3 p73_def_cs_italy_cz.log > .tools/runs6/p73_2.drv 2>&1
MAXWALL=1500 python .tools/scratch2/rundrv.py cs_italy p15cx6_nat 3 p73_ghost_cs_italy.log +tf_mode ghost > .tools/runs6/p73_3.drv 2>&1
echo alldone > .tools/runs6/p73.flag
