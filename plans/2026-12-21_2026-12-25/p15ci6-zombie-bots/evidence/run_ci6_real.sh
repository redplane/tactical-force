#!/bin/bash
# P15ci.6 real-build smoke: a Zombie match with 8 bots for ~100 s on de_dust2_cz (quiet log), then the single-player smoke
export TF_EXPECT_KIND=game
source /d/big-projects/hl-p15ci7/.tools/drv.sh
newrun ci6-real; MAXP=12
LOGF=$ROOT/dist/x64/engine.log
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 5" "map de_dust2_cz"
launch_host
waitlog host "TFNAV\|Started map\|level loaded\|Server" 240
sleep 25
send host "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 100
send host "screenshot"
sleep 3
send host "quit"
waitstop host 40
cp $LOGF $RUN/engine.log
