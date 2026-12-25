#!/bin/bash
# P15ci.5c: before / after rounds: a Zombie match with 9 human-side bots, the real 20 s countdown, N rounds.
# Per round: the groups (TFBOTZ group), the roles at the countdown's end, the bots on the high spots at the end and 16 s later (the late walk is 15 s).
# usage: run_hg.sh <name> <map> [rounds]     (the driver library is .tools/drv.sh of the worktree)
source "$(dirname "$0")/../../../../.tools/drv.sh"
NAME=${1:-hg}; MAP=${2:-cs_italy_cz}; RN=${3:-8}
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
  waitlog host "TFBOTZ groups serial=[0-9]* bots=[1-9]" 60 || exit 1
  mark host
  waitlog host "TFBOTZ countdown-end" 60 || exit 1
  sleep 1
  send host "echo ===END-$r" "tf_test_botzombie human roles" "tf_test_botzombie human groups" "tf_test_botzombie human arrived" "tf_test_botzombie human onhigh" "tf_test_botzombie human status"
  sleep 16
  send host "echo ===LATE-$r" "tf_test_botzombie human onhigh" "tf_test_botzombie human status"
  sleep 3
done
send host "quit"
waitstop host 40
