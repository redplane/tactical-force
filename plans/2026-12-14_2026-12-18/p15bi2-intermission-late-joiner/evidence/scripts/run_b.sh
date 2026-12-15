#!/bin/bash
# run_b.sh <name> <spots>   scenario (b): the client connects BEFORE the intermission and loads during it (tf_dev_intermission_on_connect)
source /d/big-projects/hl-wt/p15bi2/.tools/drv.sh
name=$1; spots=$2
newrun $name
boot host "mp_chattime 60" "tf_bot_quota 4" "tf_mode ffa" "tf_dev_intermission_autospots $spots" "tf_dev_intermission_on_connect 0" "map de_dust2_cz"
boot j1
launch_host
waitlog host "level loaded" 180 || exit 1
sleep 14
mark host; send host "tf_dev_intermission_on_connect 1"
MARK[j1]=0
launch_j j1 27016
send j1 "connect 127.0.0.1:27115"
waitlog host "dev match-end why=connect" 90
waitlog host "TFINTERMISSION join player=6" 60
waitlog host "TFINTERMISSION inithud player=6" 30
waitlog j1 "TFINTERMISSION client n=1" 90
sleep 3
mark j1; send j1 "tf_dev_intermission_dump" "screenshot"
sleep 3
mark host; send host "tf_test_intermission_join"
waitlog host "TFINTERMISSIONJOIN summary" 30
mark j1
waitlog j1 "TFMODE client" 120
sleep 15
mark j1; send j1 "tf_dev_intermission_dump" "screenshot"
sleep 4
send j1 "quit"; waitstop j1 30
sleep 2
send host "quit"; waitstop host 60
sleep 3
collect j1
