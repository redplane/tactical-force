#!/bin/bash
# run_e.sh <name>   two joiners + bots in the same intermission; j1 disconnects, j2 reconnects
source /d/big-projects/hl-wt/p15bi2/.tools/drv.sh
name=$1
newrun $name
boot host "mp_chattime 75" "tf_bot_quota 4" "tf_mode ffa" "tf_dev_intermission_autospots 4" "map de_dust2_cz"
boot j1
boot j2
launch_host
waitlog host "level loaded" 180 || exit 1
sleep 14
mark host; send host "tf_dev_match_end"
waitlog host "TFINTERMISSION server begin" 30 || exit 1
sleep 1
MARK[j1]=0; MARK[j2]=0
launch_j j1 27016
send j1 "connect 127.0.0.1:27115"
waitlog j1 "TFINTERMISSION client n=1" 120
launch_j j2 27017
send j2 "connect 127.0.0.1:27115"
waitlog j2 "TFINTERMISSION client n=1" 120
sleep 2
mark j1; send j1 "tf_dev_intermission_dump" "screenshot"
mark j2; send j2 "tf_dev_intermission_dump"
mark host; send host "tf_bot_add" "tf_bot_quota 7"
sleep 6
mark host; send host "tf_bot_quota 8" "tf_test_intermission_join"
waitlog host "TFINTERMISSIONJOIN summary" 30
sleep 2
mark host; send j1 "disconnect"
sleep 6
send j1 "quit"; waitstop j1 30
mark j2; send j2 "reconnect"
waitlog j2 "TFINTERMISSION client n=2" 90
sleep 3
mark j2; send j2 "tf_dev_intermission_dump" "screenshot"
sleep 3
mark j2
waitlog j2 "TFMODE client" 150
sleep 12
send j2 "quit"; waitstop j2 30
sleep 2
send host "quit"; waitstop host 60
sleep 3
collect j1 j2
