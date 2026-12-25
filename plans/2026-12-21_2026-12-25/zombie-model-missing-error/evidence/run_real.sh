#!/bin/bash
# Task B real-build smoke: (1) a Zombie match with 8 bots for 100 s, (2) the same with the zombie model hidden (the quiet log shows the error, no crash), (3) the single-player smoke run
export TF_EXPECT_KIND=game
source /d/big-projects/hl-botstuck/.tools/drv.sh
T=$ROOT/dist/x64/tactical-force
MODEL=$T/models/player/zombie/zombie.mdl
restore() { [ -f $MODEL.hidden ] && mv $MODEL.hidden $MODEL; }
trap 'restore; collect' EXIT
for phase in present hidden; do
  newrun real-$phase; MAXP=12
  [ $phase = hidden ] && mv $MODEL $MODEL.hidden
  boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 5" "map de_dust2_cz"
  launch_host
  sleep 60
  send host "sv_cheats 1" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal"
  sleep 100
  send host "quit"
  waitstop host 40
  cp $ROOT/dist/x64/engine.log $RUN/engine-real-$phase.log
  restore
done
cd $ROOT && cmd //c "scripts\smoke-map.bat de_dust2_cz 40" > $RUN/smoke-sp.txt 2>&1
