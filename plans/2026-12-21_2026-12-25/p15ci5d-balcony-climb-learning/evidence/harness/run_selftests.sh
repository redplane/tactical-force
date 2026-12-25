#!/bin/bash
# the self-test suites and the live climb checks on one map: run_selftests.sh <name> <map>
source "$(dirname "$0")/drv.sh"
NAME=$1; MAP=$2
newrun $NAME; MAXP=12
trap 'collect' EXIT
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 60" "map $MAP"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 12
send host "god" "tf_nav_selftest" "tf_bot_selftest" "tf_zombie_selftest" "tf_navmesh_selftest" "tf_climb_selftest" "tf_test_botreroute ledger" "tf_test_climb plans" "tf_test_climb queue" "tf_test_climb store" "echo ===SELFTESTS-END"
waitlog host "===SELFTESTS-END" 120
sleep 3
send host "quit"
waitstop host 40
