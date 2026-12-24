#!/bin/bash
# real-build smoke: a Zombie match with 8 bots for ~110 s on cs_italy_cz (quiet log), then the single-player smoke
export TF_EXPECT_KIND=game
source /d/big-projects/hl-botstuck/.tools/drv.sh
newrun zr-real; MAXP=12
LOGF=$ROOT/dist/x64/engine.log
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 5" "map cs_italy_cz"
launch_host
sleep 40
send host "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 110
send host "screenshot"
sleep 3
send host "quit"
waitstop host 40
cp $LOGF $RUN/engine.log
