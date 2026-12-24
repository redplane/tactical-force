#!/bin/bash
# P15ci.5b: arrival at the camp spot, a Zombie match with 9 bots on de_dust2_cz, the real 20 s countdown, N rounds. usage: run_arrive.sh <name> [rounds]
source /d/big-projects/hl-p15cg6/.tools/drv.sh
NAME=${1:-arr}; RN=${2:-6}
newrun $NAME; MAXP=12
trap 'collect' EXIT
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 5" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal"
sleep 15
for r in $(seq 1 $RN); do
  mark host
  send host "echo ===ROUND-$r" "tf_dev_round_restart"
  waitlog host "TFBOTZ countdown-end" 60 || exit 1
  sleep 1
  send host "echo ===END-$r" "tf_test_botzombie human groups" "tf_test_botzombie human arrived" "tf_test_botzombie human status"
  sleep 12
done
send host "quit"
waitstop host 40
