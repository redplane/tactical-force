#!/bin/bash
source /d/big-projects/hl-p15cg6/.tools/drv.sh
newrun bp-$1; MAXP=8
trap 'collect' EXIT
boot host "tf_mode zombie" "setinfo _tfteam 2" "mp_roundtime 9" "tf_dev_zombie_countdown 120" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 8
send host "echo ===ST" "tf_test_zombie match" "tf_test_zombie look" "tf_test_zombie zombify" "tf_test_zombie body" "tf_test_zombie speed" "echo ===ST-DONE"
waitlog host "===ST-DONE" 60 || exit 1
sleep 3
send host "tf_dev_bot_pause 1" "tf_dev_zombie_make 3" "tf_dev_zombie_make 4" "tf_dev_setpos 200 2284 -88 0 0" "tf_dev_bot_place 3 330 2255 -88 0" "tf_dev_bot_place 4 330 2315 -88 0"
sleep 5
send host "tf_dev_zombie_dump" "echo ===BEHIND" "screenshot"
sleep 3
send host "tf_dev_zombie_make 1" "tf_dev_setpos 200 2284 -88 0 0"
sleep 8
send host "echo ===IDLE" "screenshot"
sleep 3
send host "quit"
waitstop host 40
