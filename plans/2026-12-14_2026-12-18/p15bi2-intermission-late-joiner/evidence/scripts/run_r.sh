#!/bin/bash
# run_r.sh <name>   real-build smoke: FFA de_dust2_cz, 8 bots, mp_ffa_fraglimit 10; one late join; no dev commands
export TF_EXPECT_KIND=game
source /d/big-projects/hl-wt/p15bi2/.tools/drv.sh
name=$1
newrun $name
boot host "mp_chattime 60" "mp_ffa_fraglimit 10" "tf_bot_quota 8" "tf_mode ffa" "map de_dust2_cz"
boot j1
launch_host
waitlog host "level loaded" 180 || exit 1
waitlog host "TFINTERMISSION server begin" 900 || exit 1
sleep 1
MARK[j1]=0
launch_j j1 27016
send j1 "connect 127.0.0.1:27115"
waitlog j1 "TFINTERMISSION client n=1" 120
sleep 3
send j1 "screenshot"
waitlog host "TFINTERMISSION inithud player=6" 20
mark j1
waitlog j1 "TFMODE client" 120
sleep 15
send j1 "quit"; waitstop j1 30
sleep 2
send host "quit"; waitstop host 60
sleep 3
collect j1
