#!/bin/bash
# usage: run.sh <cfgname without .cfg> [map]  : clean scrshots, run SP, save the engine log to logs/<name>.log
N=$1; MAP=${2:-fy_dust_c11}
rm -f /d/big-projects/hl/dist/x64/tactical-force/scrshots/*.png
bash /d/big-projects/hl/.tools/p12i/runsp.sh $N.cfg $MAP
cp /d/big-projects/hl/dist/x64/engine.log /d/big-projects/hl/.tools/p12i/logs/$N.log
