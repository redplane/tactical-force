#!/bin/bash
# P15ci.5d: R rounds of a Zombie match with 9 bots (the real countdown), balcony occupancy sampled at the countdown's end, +15 s and +45 s of every round.
# usage: run_rounds.sh <name> <map> <rounds> ; env CFGX="cfg line;cfg line" (extra boot lines), RESET=1 (tf_dev_climblearn_reset after the map loads)
source "$(dirname "$0")/drv.sh"
NAME=$1; MAP=$2; RN=$3
newrun $NAME; MAXP=12
trap 'collect' EXIT
IFS=";" read -ra XC <<< "${CFGX:-}"
boot host "${XC[@]}" "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 5" "tf_bot_debug 1" "map $MAP"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
[ -n "${RESET:-}" ] && { send host "tf_dev_climblearn_reset"; sleep 1; }
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal"
sleep 15
for r in $(seq 1 $RN); do
  mark host
  send host "echo ===ROUND-$r" "tf_dev_round_restart"
  waitlog host "TFBOTZ countdown-end" 80 || exit 1
  send host "echo ===S-$r-0" "tf_test_botzombie human status"
  sleep 15
  send host "echo ===S-$r-15" "tf_test_botzombie human status"
  sleep 30
  send host "echo ===S-$r-45" "tf_test_botzombie human status"
  sleep 2
done
send host "tf_dev_climblearn_info" "echo ===DONE"
sleep 3
send host "quit"
waitstop host 40
