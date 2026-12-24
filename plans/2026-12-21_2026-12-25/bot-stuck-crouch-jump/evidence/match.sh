#!/bin/bash
# usage: match.sh <run> <mode> <seconds> <legacy 0|1>
source /d/big-projects/hl-botstuck/.tools/drv.sh
newrun $1
MODE=$2; SECS=$3; LEG=$4
boot host "tf_bot_debug 1"
launch_host
sleep 20
send host "tf_mode $MODE" "sv_cheats 1" "mp_freezetime 3" "mp_roundtime 3" "mp_round_restart_delay 1" "map de_dust2_cz"
sleep 50
send host "sv_cheats 1" "tf_bot_debug 1" "god" "notarget" "tf_test_botreroute track 221" "tf_bot_add t normal" "tf_bot_add t normal" "tf_bot_add t hard" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add ct normal" "tf_bot_add ct easy" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct hard" "tf_test_botreroute legacy $LEG"
sleep $SECS
send host "tf_bot_list"
sleep 5
send host "quit"
waitstop host 30
collect
