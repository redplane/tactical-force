#!/bin/bash
# Task A: arrival at the camp spot, a Zombie match with 9 bots, the real 20 s countdown, N rounds (the P15ci.5b harness, map as a parameter).
# usage: run_arrive.sh <name> <map> [rounds]
source /d/big-projects/hl-botstuck/.tools/drv.sh
NAME=${1:-arr}; MAP=${2:-de_dust2_cz}; RN=${3:-6}
newrun $NAME; MAXP=12
trap 'collect' EXIT
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 5" "map $MAP"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal"
sleep 15
for r in $(seq 1 $RN); do
  mark host
  send host "echo ===ROUND-$r" "tf_dev_round_restart"
  # the restart may cut a countdown that is still running (that countdown-end line would be 0..5 s in): wait for the build of the NEW countdown, then for its end (the full 20 s)
  waitlog host "TFBOTZ groups serial=[0-9]* bots=[1-9]" 60 || exit 1
  mark host
  waitlog host "TFBOTZ countdown-end" 60 || exit 1
  sleep 1
  send host "echo ===END-$r" "tf_test_botzombie human groups" "tf_test_botzombie human arrived" "tf_test_botzombie human status"
  sleep 12
done
send host "quit"
waitstop host 40
