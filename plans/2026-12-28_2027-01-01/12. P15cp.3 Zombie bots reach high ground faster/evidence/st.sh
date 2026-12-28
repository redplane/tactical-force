#!/bin/bash
source /d/big-projects/hl-p15cp3/.tools/drv.sh
newrun $1; MAP=${2:-cs_italy_cz}
trap 'collect' EXIT
LOGF=$ROOT/dist/x64/engine.log
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 60" "tf_dev_zombie_countdown 5" "tf_dev_zombie_pick 2" "map $MAP"
MAXP=12
launch_host
waitlog host "level loaded" 300 || exit 1
sleep 8
send host "god" "notarget" "tf_bot_add t normal" "tf_bot_add t normal" "tf_bot_add t normal" "tf_bot_add t normal"
sleep 6
mark host
send host "echo ===ROUND" "tf_dev_round_restart"
waitlog host "TFZOMBIE select living" 60 || exit 1
sleep 3
send host "echo ===SELFTESTS" "tf_bot_selftest" "tf_zombie_selftest" "tf_nav_selftest" "tf_navmesh_selftest" "echo ===SELFTESTS-DONE"
sleep 20
send host "echo ===KNOCK" "tf_dev_zombie_make 2" "tf_dev_zombie_make 3" "tf_dev_zombie_human 4" "tf_dev_zombie_human 5" "tf_test_zombie knock climb 2 4" "tf_test_zombie knock 2 4"
sleep 4
send host "echo ===END" "quit"
waitstop host 40
