#!/bin/bash
source /d/big-projects/hl-botstuck/.tools/drv.sh
newrun zr-post
boot host "tf_mode zombie" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "echo ===SELFTESTS" "tf_bot_selftest" "tf_zombie_selftest" "tf_navmesh_selftest" "echo ===SELFTESTS-DONE"
sleep 15
send host "quit"
waitstop host 40
collect
