#!/bin/bash
# usage: zr2.sh <run> <legs "0" or "1 0">
source /d/big-projects/hl-botstuck/.tools/drv2.sh
newrun $1; MAP=${MAP:-cs_italy_cz}; SPOTS=${SPOTS:-zr_spots_italy.txt}; SECS=${SECS:-35}; LEGS=$2
trap 'collect' EXIT
LOGF=$ROOT/dist/x64/engine.log
boot host ${DBG:+"tf_bot_debug 1"} "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 60" "tf_dev_zombie_countdown 5" "tf_dev_zombie_pick 2" "map $MAP"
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
  send host "tf_test_bot_trace ${TRACE:-3} 100" "echo ===LEGACY-$L" "tf_test_zreach shots ${SHOTS:-0}" "tf_test_botzombie zombie force 0" "tf_test_zreach legacy $L" "tf_test_zreach run $SPOTS $SECS ${NZ:-4} 0"
  n=$(grep -a -c "TFZREACH summary" $LOGF)
  for i in $(seq 1 400); do sleep 5; [ $(grep -a -c "TFZREACH summary" $LOGF) -gt $n ] && break; done
done
if [ -n "$SELF" ]; then
send host "echo ===SELFTESTS" "tf_bot_selftest" "tf_zombie_selftest" "tf_navmesh_selftest" "tf_nav_selftest" "echo ===SELFTESTS-DONE"
sleep 12
fi
send host "quit"
waitstop host 40
