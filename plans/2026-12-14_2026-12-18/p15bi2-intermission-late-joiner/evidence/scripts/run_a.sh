#!/bin/bash
# run_a.sh <name> <mode> <spots> [map]   scenario (a): one joiner during the intermission
source /d/big-projects/hl-wt/p15bi2/.tools/drv.sh
name=$1; mode=$2; spots=$3; map=${4:-de_dust2_cz}; EXTRA=${EXTRA_HOST:-}
newrun $name
boot host "mp_chattime ${CHAT:-60}" "tf_bot_quota 4" "tf_mode $mode" "tf_dev_intermission_autospots $spots" $EXTRA "map $map"
boot j1
launch_host
waitlog host "level loaded" 180 || exit 1
sleep 14
mark host; send host "tf_dev_match_end"
waitlog host "TFINTERMISSION server begin" 30 || exit 1
sleep 1
mark j1 2>/dev/null; MARK[j1]=0
launch_j j1 27016
send j1 "connect 127.0.0.1:27115"
waitlog j1 "TFINTERMISSION client n=1" 120
sleep 3
mark j1; send j1 "tf_dev_intermission_dump" "screenshot" "tf_loadout_menu"
waitlog j1 "TFLOADOUT client B decision" 20
sleep 2
mark host; send j1 "jointeam 1"
waitlog host "TFINTERMISSION refuse" 15
mark host; send host "tf_bot_quota 7"
sleep 6
mark host; send host "tf_bot_quota 8" "tf_test_intermission_join"
waitlog host "TFINTERMISSIONJOIN summary" 30
# the map change
mark j1
waitlog j1 "TFMODE client" 120
sleep 15
mark j1; send j1 "tf_dev_intermission_dump" "screenshot"
sleep 5
send j1 "quit"; waitstop j1 30
sleep 2
send host "quit"; waitstop host 60
sleep 3
collect j1
