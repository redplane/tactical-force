#!/bin/bash
# usage: zrun.sh <run> <p3legacy 0|1> <spots file> <secs> [map] [holder: bot|frozen]
source /d/big-projects/hl-p15cp3/.tools/drv.sh
newrun $1; P3=$2; SPOTS=$3; SECS=$4; MAP=${5:-cs_italy_cz}; HOLD=${6:-bot}
trap 'collect' EXIT
LOGF=$ROOT/dist/x64/engine.log
rm -f $TFDIR/maps/$MAP.tfclimb
boot host "tf_bot_debug 1" "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 90" "tf_dev_zombie_countdown 5" "tf_dev_zombie_pick 2" "map $MAP"
MAXP=12
launch_host
waitlog host "level loaded" 300 || exit 1
sleep 8
send host "god" "notarget" "tf_bot_add t normal" "tf_bot_add t normal" "tf_bot_add t normal" "tf_bot_add t normal" "tf_bot_add t normal"
sleep 8
mark host
send host "echo ===ROUND" "tf_dev_round_restart"
waitlog host "TFZOMBIE select living" 60 || exit 1
sleep 4
send host "tf_dev_zombie_make 2" "tf_dev_zombie_make 3" "tf_dev_zombie_make 4" "tf_dev_zombie_make 5"
sleep 3
H=""; [ "$HOLD" = bot ] && H="holder=bot"
send host "echo ===P3LEGACY-$P3" "tf_test_botzombie zombie force 0" "tf_test_zreach p3legacy $P3" "tf_test_zreach shots ${SHOTS:-0}" "tf_test_zreach run $SPOTS $SECS 4 0 $H"
n=$(grep -a -c "TFZREACH summary" $LOGF)
for i in $(seq 1 1200); do sleep 5; [ $(grep -a -c "TFZREACH summary" $LOGF) -gt $n ] && break; done
if [ -n "$SELF" ]; then
send host "echo ===SELFTESTS" "tf_bot_selftest" "tf_zombie_selftest" "tf_nav_selftest" "echo ===SELFTESTS-DONE"
sleep 15
fi
send host "quit"
waitstop host 40
