#!/bin/bash
# P15ci.2 run c: a second human client as zombie (prediction), a corpse, the next round
source /d/big-projects/hl-p15cg6/.tools/drv.sh
newrun ci2-c; MAXP=6
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 9" "map de_dust2_cz"
boot j1 "setinfo _tfteam 2" "cl_showerror 1"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
launch_j j1 27116
send j1 "connect 127.0.0.1:27115"
waitlog host "TFTEAM join player=2" 150 || exit 1
sleep 10
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 12
send host "tf_dev_bot_pause 1" "tf_dev_setpos 200 2284 -88 0 0" "tf_dev_bot_place 3 330 2255 -88 180" "tf_dev_bot_place 4 330 2315 -88 180"
send host "tf_dev_speed_log 0.25"
sleep 12
send host "echo ===J1-ZOMBIE" "tf_dev_zombie_make 2" "tf_dev_zombie_make 3"
sleep 3
send j1 "tf_dev_setpos 256 2464 -88 270 0" "echo ===J1-RUN"
sleep 2
send j1 "+forward"
sleep 4
send j1 "-forward" "echo ===J1-RUN-DONE"
sleep 1
send j1 "echo ===J1-STOP-GO" "tf_dev_setpos 256 2464 -88 270 0"
sleep 1
send j1 "+forward"
sleep 1.5
send j1 "-forward" "+back"
sleep 1
send j1 "-back" "+moveleft" "+jump"
sleep 1.2
send j1 "-jump" "-moveleft" "echo ===J1-DONE"
sleep 2
send host "tf_test_zombie speed" "tf_dev_kill 3" "echo ===KILLED"
sleep 5
send host "tf_dev_setpos 250 2285 -60 0 0" "echo ===CORPSE" "screenshot"
sleep 3
send host "tf_dev_setpos 330 2330 -40 270 30" "echo ===CORPSE-SIDE" "screenshot"
sleep 3
send host "tf_dev_round_time 3" "echo ===ROUND-CLOCK"
waitlog host "TFZOMBIE round-end" 90 || true
sleep 12
send host "echo ===NEXT-ROUND" "tf_test_zombie look" "tf_test_zombie speed" "screenshot" "echo ===NEXT-ROUND-DONE"
sleep 4
send j1 "quit"
sleep 2
send host "quit"
waitstop host 40; waitstop j1 40
collect j1
