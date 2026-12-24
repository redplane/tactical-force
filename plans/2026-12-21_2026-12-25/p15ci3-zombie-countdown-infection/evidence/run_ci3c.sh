#!/bin/bash
# P15ci.3 run c: the countdown on screen (15 and 10), the selection moment, a late joiner during the countdown (spawns) and one after the selection (waits), waiting for players
source /d/big-projects/hl-p15cg6/.tools/drv.sh
newrun ci3-c; MAXP=8
trap 'collect j1' EXIT
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 9" "tf_dev_zombie_countdown 45" "map de_dust2_cz"
boot j1 "setinfo _tfteam 2"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 6
mark host
send host "tf_dev_round_restart"
waitlog host "TFZOMBIE countdown start" 60 || exit 1
launch_j j1 27116
send j1 "connect 127.0.0.1:27115"
waitlog host "TFZOMBIE countdown n=15 " 60 || exit 1
send host "screenshot"
waitlog host "TFZOMBIE countdown n=10 " 20 || exit 1
send host "screenshot"
waitlog host "TFZOMBIE select" 40 || exit 1
send host "screenshot" "echo ===SELECTED"
sleep 3
send host "tf_test_zombie round"
sleep 2
send j1 "disconnect"
sleep 3
mark host
send j1 "connect 127.0.0.1:27115"
waitlog host "late-join player=" 60 || true
sleep 3
send host "tf_test_zombie round" "echo ===DONE"
sleep 3
send j1 "quit"
send host "quit"
waitstop host 40; waitstop j1 40
