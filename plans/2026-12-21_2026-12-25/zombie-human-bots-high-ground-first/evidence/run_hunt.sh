#!/bin/bash
# P15ci.5c: where does a hunter go who leaves the balcony? (quick: tf_dev_bot_zombie_quiet 5). usage: run_hunt.sh <name> [goto node of the hunter, default 486]
source "$(dirname "$0")/../../../../.tools/drv.sh"
NAME=${1:-hunt}; NODE=${2:-486}
newrun $NAME; MAXP=12
trap 'collect' EXIT
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 60" "tf_dev_zombie_countdown 25" "tf_dev_zombie_pick 2" "tf_dev_bot_zombie_quiet 5" "map cs_italy_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 10
mark host
send host "echo ===ROUND" "tf_dev_round_restart"
waitlog host "TFBOTZ groups serial=[0-9]* bots=[1-9]" 60 || exit 1
sleep 2
send host "tf_test_botzombie human trait 3 aggressive" "tf_test_botzombie human trait 4 neutral" "tf_test_botzombie human trait 5 defensive" \
  "tf_dev_bot_place 3 ${PLACE:--1084 796 196 225}" "tf_test_botzombie human goto 3 $NODE"
mark host
waitlog host "TFBOTZ countdown-end" 60 || exit 1
send host "echo ===END" "tf_test_botzombie zombie hide 2" "tf_test_botzombie zombie freeze 2"
for i in 1 2 3 4 5 6 7 8; do sleep 8; send host "echo ===P$i" "tf_test_botzombie human status"; done
send host "quit"
waitstop host 40
