#!/bin/bash
# P15ci.2 run d: a killed zombie lying on the floor, the next round makes everybody a human again
source /d/big-projects/hl-p15cg6/.tools/drv.sh
newrun ci2-d; MAXP=6
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 9" "mp_round_restart_delay 2" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 10
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 14
send host "tf_dev_bot_pause 1" "tf_dev_setpos 200 2284 -88 0 0" "tf_dev_bot_place 2 330 2255 -88 180" "tf_dev_bot_place 3 330 2315 -88 180"
sleep 4
send host "tf_dev_zombie_make 2" "tf_dev_zombie_make 1 1500"
sleep 3
send host "tf_dev_setpos 270 2255 -70 0 0" "echo ===ZOMBIE-LIVE" "screenshot"
sleep 3
send host "echo ===KILL" "tf_dev_kill 2"
sleep 5
send host "tf_dev_setpos 330 2200 -60 90 15" "echo ===CORPSE-SIDE" "screenshot"
sleep 3
send host "tf_dev_setpos 250 2255 -40 0 25" "echo ===CORPSE-FRONT" "screenshot"
sleep 3
send host "tf_dev_round_time 3" "echo ===ROUND-CLOCK"
waitlog host "TFZOMBIE round-end" 120 || true
sleep 15
send host "echo ===NEXT-ROUND" "tf_test_zombie look" "tf_test_zombie speed" "screenshot" "echo ===NEXT-ROUND-DONE"
sleep 4
send host "quit"
waitstop host 40
collect
