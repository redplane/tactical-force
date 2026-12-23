#!/bin/bash
# run_cg8.sh <name> <cycles>: P15cg.8 - back weapons, a ghost kill (kill cam) and N map changes, then quit; host = Rebel ghost, j1 = Special Force client, 2 bots
source /d/big-projects/hl-p15cg6/.tools/drv.sh
name=$1; cycles=${2:-3}; MAXP=6
newrun $name
boot host "tf_mode ghost" "setinfo _tfteam 1" "mp_freezetime 3" "mp_roundtime 9" "mp_round_restart_delay 1" "map de_dust2_cz"
boot j1 "setinfo _tfteam 2"
launch_host
waitlog host "level loaded" 180 || exit 1
sleep 8
launch_j j1 27116
send j1 "connect 127.0.0.1:27115"
waitlog host "TFTEAM join player=2" 150 || exit 1
sleep 8
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_test_give 1 weapon_ballisticshield"
sleep 5
send host "use weapon_knife" "tf_backweapon_debug 1" "tf_dev_setpos 256 2464 -88 270 0"
send j1 "tf_dev_setpos 256 2428 -88 90 0"
sleep 4
send host "+attack"
sleep 0.3
send host "-attack"
sleep 6
for c in $(seq 1 $cycles); do
  for m in as_oilrig de_dust2_cz; do
    mark host; mark j1
    send host "changelevel $m"
    waitlog host "level loaded" 120 || { echo "NO LEVEL LOADED $m"; break 2; }
    sleep 10
    echo "[$(date +%T)] cycle $c map $m done"
    send host "tf_test_give 1 weapon_ballisticshield" "use weapon_knife"
    sleep 2
  done
done
send j1 "quit"
sleep 2
send host "quit"
waitstop host 40; waitstop j1 40
collect j1
