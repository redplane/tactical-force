#!/bin/bash
# usage: shots.sh <run> <p3legacy> "<view x y z pitch yaw>" [n]
source /d/big-projects/hl-p15cp3/.tools/drv.sh
newrun $1; P3=$2; VIEW=$3; N=${4:-16}
trap 'collect' EXIT
LOGF=$ROOT/dist/x64/engine.log
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 90" "tf_dev_zombie_countdown 5" "tf_dev_zombie_pick 2" "map cs_italy_cz"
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
send host "tf_test_botzombie zombie force 0" "tf_test_zreach p3legacy $P3" "tf_test_zreach run ${SPOTS:-spots_s.txt} 40 4 0 holder=bot"
sleep 12
for i in $(seq 1 $N); do
  send host "tf_dev_navmesh_goto $VIEW" "screenshot"
  sleep 2.5
done
send host "quit"
waitstop host 40
