#!/bin/bash
# usage: scene2.sh <runname> <map> <spotsfile in mod folder> <secs per spot> "<legacy list e.g. 1 0>"
source /d/big-projects/hl-botstuck/.tools/drv.sh
newrun $1; MAP=$2; SPOTS=$3; SECS=$4; LEGS=$5
trap 'collect' EXIT
LOGF=$ROOT/dist/x64/engine.log
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 60" "tf_dev_zombie_countdown 5" "tf_dev_zombie_pick 2" "map $MAP"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "tf_bot_add t normal" "tf_bot_add t normal" "tf_bot_add t normal" "tf_bot_add t normal"
sleep 8
send host "echo ===ROUND" "tf_dev_round_restart"
waitlog host "TFZOMBIE select living" 60 || exit 1
sleep 8
send host "tf_dev_zombie_make 3" "tf_dev_zombie_make 4" "tf_dev_zombie_make 5" "tf_dev_zombie_make 2"
sleep 3
for L in $LEGS; do
  send host "echo ===LEGACY-$L" "tf_test_zreach shots 1" "tf_test_botzombie zombie force 0" "tf_test_zreach legacy $L" "tf_test_zreach run $SPOTS $SECS 4 0 $STARTS"
  n=$(grep -a -c "TFZREACH summary" $LOGF)
  for i in $(seq 1 400); do sleep 5; [ $(grep -a -c "TFZREACH summary" $LOGF) -gt $n ] && break; done
done
send host "echo ===SELFTESTS" "tf_bot_selftest" "tf_zombie_selftest" "tf_navmesh_selftest" "echo ===SELFTESTS-DONE"
sleep 12
send host "quit"
waitstop host 40
