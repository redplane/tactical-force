#!/bin/bash
# run_s.sh <name>   single-player fy_dust_c11 (deathmatch 0): the intermission twice, no join line
source /d/big-projects/hl-wt/p15bi2/.tools/drv.sh
name=$1
newrun $name
boot host "mp_chattime 5" "deathmatch 0" "tf_dev_intermission_autospots 0" "map fy_dust_c11"
launch_host
waitlog host "level loaded" 180 || exit 1
sleep 12
mark host; send host "tf_test_intermission" "tf_intermission_selftest" "tf_intermission_join_selftest" "echo ===SP-ST-DONE"
waitlog host "===SP-ST-DONE" 60
mark host; send host "tf_dev_match_end"
waitlog host "TFINTERMISSION client n=1" 60
waitlog host "TFINTERMISSION dev sp-change" 60
waitlog host "level loaded" 120
sleep 10
mark host; send host "tf_dev_intermission_autospots 2" "tf_dev_match_end"
waitlog host "TFINTERMISSION client n=" 60
waitlog host "TFINTERMISSION dev sp-change" 60
waitlog host "level loaded" 120
sleep 8
send host "quit"; waitstop host 60
sleep 2
collect
