#!/bin/bash
# P15ci.4 run d: real build (BUILD_KIND game), Zombie match with 5 bots for 110 s, the host presses T every 4 s (a zombie's skill or a human's fire-mode key), quiet engine.log
export TF_EXPECT_KIND=game
source /d/big-projects/hl-p15cg6/.tools/drv.sh
newrun ci4-d; MAXP=8
trap 'collect' EXIT
boot host "tf_mode zombie" "mp_roundtime 3" "tf_bot_quota_mode fill" "tf_bot_quota 5" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || waitlog host "Started" 60
sleep 20
for i in $(seq 1 22); do send host "switch_fire_mode"; sleep 4; done
send host "quit"
waitstop host 40
