#!/bin/bash
# usage: run_set.sh name...   : run each cfg p12i_<name>.cfg in SP and make the screenshot montage
for n in "$@"; do
  echo "== $n"; bash /d/big-projects/hl/.tools/p12i/run.sh p12i_$n
  bash /d/big-projects/hl/.tools/p12i/shots.sh $n | tail -1
done
