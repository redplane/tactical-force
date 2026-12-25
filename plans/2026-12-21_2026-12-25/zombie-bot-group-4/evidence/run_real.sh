#!/bin/bash
# Task A: real-build smoke: a Zombie match with 8 bots for 150 s on de_dust2_cz (the quiet log), then the single-player smoke run
export TF_EXPECT_KIND=game
source /d/big-projects/hl-botstuck/.tools/drv.sh
newrun real; MAXP=12
trap 'collect' EXIT
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 5" "map de_dust2_cz"
launch_host
sleep 60
send host "sv_cheats 1" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 150
send host "quit"
waitstop host 40
cp $ROOT/dist/x64/engine.log $RUN/engine-real-zombie.log
cd $ROOT && cmd //c "scripts\smoke-map.bat de_dust2_cz 40" > $RUN/smoke-sp.txt 2>&1
