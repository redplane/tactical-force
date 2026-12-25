#!/bin/bash
# P15ci.5c: the climb as independent trials. Per trial a fresh map load (the map-wide closed links are per map load), one human bot, a long countdown (no zombie),
# the bot put at the foot of the cs_italy_cz west balcony and sent to deck node 486; ok when it stands on the deck 25 s later.
# usage: run_climbtrials.sh <name> <careful 1|0> [trials]     careful 0 = tf_dev_bot_climb_careful 0 (the behaviour before P15ci.5c)
source "$(dirname "$0")/../../../../.tools/drv.sh"
NAME=${1:-trials}; CAREFUL=${2:-1}; RN=${3:-6}
newrun $NAME; MAXP=12
trap 'collect' EXIT
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 60" "tf_dev_zombie_countdown 600" "tf_dev_bot_climb_careful $CAREFUL" "map cs_italy_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 6
for r in $(seq 1 $RN); do
  mark host
  send host "echo ===TRIAL-$r" "map cs_italy_cz"
  waitlog host "level loaded" 120 || exit 1
  sleep 6
  send host "god" "tf_bot_add ct normal"
  sleep 6
  mark host
  send host "tf_dev_round_restart"
  waitlog host "TFBOTZ groups serial=[0-9]* bots=[1-9]" 60 || exit 1
  sleep 2
  send host "tf_dev_bot_place 2 -846 880 44 270" "tf_test_botzombie human goto 2 486"
  sleep 25
  send host "echo ===RESULT-$r" "tf_test_botzombie human status"
  sleep 2
done
send host "quit"
waitstop host 40
