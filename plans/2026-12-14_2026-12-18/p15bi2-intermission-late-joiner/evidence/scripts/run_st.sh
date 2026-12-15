#!/bin/bash
# run_st.sh <name> <mode> <map> <cmd>...   self-tests on a host only (MP)
source /d/big-projects/hl-wt/p15bi2/.tools/drv.sh
name=$1; mode=$2; map=$3; shift 3
newrun $name
boot host "mp_chattime 60" "tf_bot_quota 4" "tf_mode $mode" "tf_dev_intermission_autospots 0" "map $map"
launch_host
waitlog host "level loaded" 180 || exit 1
sleep 14
mark host; send host "$@" "echo ===ST-DONE"
waitlog host "===ST-DONE" 240
sleep 2
send host "quit"; waitstop host 60
sleep 2
collect
