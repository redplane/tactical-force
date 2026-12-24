#!/bin/bash
# P15ci.3 run d: real build (BUILD_KIND game), Zombie match with 5 bots for 120 s (countdown, selection, infections), quiet engine.log
export TF_EXPECT_KIND=game
source /d/big-projects/hl-p15cg6/.tools/drv.sh
newrun ci3-d; MAXP=8
boot host "tf_mode zombie" "mp_roundtime 3" "tf_bot_quota_mode fill" "tf_bot_quota 5" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || waitlog host "Started" 60
sleep 100
send host "quit"
waitstop host 40
collect
