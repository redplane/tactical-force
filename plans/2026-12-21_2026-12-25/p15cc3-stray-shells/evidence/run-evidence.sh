#!/bin/bash
# usage: run-evidence.sh <cfg> [extra engine args]   (test build, scratch loadout dir, no mouse capture)
WT=D:/big-projects/hl-p15cc3
cfg=$1; shift
cd $WT && TF_EXPECT_KIND=test TF_LOADOUT_DIR="$WT/.tools/loadout" TF_NO_MOUSE=1 cmd //c "scripts\run.bat x64 $* +exec $cfg"
