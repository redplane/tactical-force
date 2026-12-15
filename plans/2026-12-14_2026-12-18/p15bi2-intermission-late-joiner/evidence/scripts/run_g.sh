#!/bin/bash
# run_g.sh <name>   last second: mp_chattime 8, the client connects 5 s after the intermission begins
source /d/big-projects/hl-wt/p15bi2/.tools/drv.sh
name=$1; DELAY=${2:-5}; CHATT=${3:-8}
newrun $name
boot host "mp_chattime $CHATT" "tf_bot_quota 4" "tf_mode ffa" "tf_dev_intermission_autospots 4" "map de_dust2_cz"
boot j1
launch_host
waitlog host "level loaded" 180 || exit 1
sleep 14
mark host; send host "tf_dev_match_end"
waitlog host "TFINTERMISSION server begin" 30 || exit 1
sleep $DELAY
MARK[j1]=0
launch_j j1 27016
send j1 "connect 127.0.0.1:27115"
sleep 45
send j1 "tf_dev_intermission_dump"
sleep 20
send j1 "quit"; waitstop j1 30
sleep 2
send host "quit"; waitstop host 60
sleep 3
collect j1
