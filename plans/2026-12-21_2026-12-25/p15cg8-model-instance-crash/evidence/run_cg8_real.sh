#!/bin/bash
# real build smoke: Ghost listen server with 2 bots and a client, 4 map changes, quit
export TF_EXPECT_KIND=game
source /d/big-projects/hl-p15cg6/.tools/drv.sh
name=$1; MAXP=6
newrun $name
boot host "tf_mode ghost" "setinfo _tfteam 1" "mp_freezetime 3" "mp_roundtime 9" "map de_dust2_cz"
boot j1 "setinfo _tfteam 2"
launch_host
sleep 45
launch_j j1 27116
send j1 "connect 127.0.0.1:27115"
sleep 40
send host "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 15
for m in as_oilrig de_dust2_cz as_oilrig de_dust2_cz; do
  send host "changelevel $m"
  sleep 35
  echo "[$(date +%T)] $m"
done
send j1 "quit"
sleep 3
send host "quit"
waitstop host 40; waitstop j1 40
collect j1
