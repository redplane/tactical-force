#!/bin/bash
# P15ci.5c: the climb, repeated. One human bot, a long countdown (no zombie), put at the foot of the cs_italy_cz west balcony and sent to deck node 486, N times.
# usage: run_climbrep.sh <name> <careful 1|0> [reps]     careful 0 = tf_dev_bot_climb_careful 0 (the behaviour before P15ci.5c: a human bot climbs like any bot)
source "$(dirname "$0")/../../../../.tools/drv.sh"
NAME=${1:-climbrep}; CAREFUL=${2:-1}; RN=${3:-8}
newrun $NAME; MAXP=12
trap 'collect' EXIT
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 60" "tf_dev_zombie_countdown 600" "tf_dev_bot_climb_careful $CAREFUL" "map cs_italy_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "tf_bot_add ct normal"
sleep 8
send host "echo ===ROUND" "tf_dev_round_restart"
waitlog host "TFBOTZ groups serial=[0-9]* bots=[1-9]" 60 || exit 1
sleep 2
for r in $(seq 1 $RN); do
  mark host
  send host "echo ===REP-$r" "tf_dev_bot_place 2 -846 880 44 270" "tf_test_botzombie human goto 2 486"
  sleep 26
  send host "tf_test_botzombie human status"
  sleep 2
done
send host "quit"
waitstop host 40
