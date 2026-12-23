#!/bin/bash
# run_cg6.sh <name> <scenario>: host = Rebel ghost (knife in hand, shield on back), j1 = Special Force client
source /d/big-projects/hl-p15cg6/.tools/drv.sh
name=$1; MAXP=4
newrun $name
boot host "tf_mode ghost" "setinfo _tfteam 1" "mp_freezetime 3" "mp_roundtime 9" "mp_round_restart_delay 1" "map de_dust2_cz"
boot j1 "setinfo _tfteam 2"
launch_host
waitlog host "level loaded" 180 || exit 1
sleep 10
launch_j j1 27116
send j1 "connect 127.0.0.1:27115"
waitlog host "TFTEAM join player=2" 150 || exit 1
sleep 12
if [ -n "$NOSHIELD" ]; then send host "god"; else send host "god" "tf_test_give 1 weapon_ballisticshield"; fi
sleep 4
if [ -n "$NOLIGHT" ]; then send host "use ${USEW:-weapon_knife}" "tf_backweapon_debug 1" "tf_dev_setpos 200 2284 -88 0 0"; else send host "use ${USEW:-weapon_knife}" "tf_backweapon_debug 1" "tf_dev_setpos 200 2284 -88 0 0" "tf_dev_ghost_light 256 2384 -20 400"; fi
send j1 "tf_dev_setpos 256 2464 -88 270 0" "tf_backweapon_debug 1"
sleep 6
send j1 "echo ===SF-STILL" "tf_ghost_clientdump" "screenshot"
sleep 3
send host "tf_dev_ghost_drive 1 60 0"
sleep 3
send j1 "echo ===SF-WALK" "tf_ghost_clientdump" "screenshot"
sleep 2
send host "tf_dev_ghost_drive 1 250 0"
sleep 3
send j1 "echo ===SF-RUN" "tf_ghost_clientdump" "screenshot"
sleep 2
send host "tf_dev_ghost_drive 1 0" "tf_dev_setpos 200 2284 -88 0 0"
sleep 6
send j1 "echo ===SF-STILL2" "screenshot"
sleep 3
send host "tf_dev_ghost_strike 1"
sleep 1
send j1 "echo ===SF-STRIKE" "screenshot"
sleep 3
send j1 "quit"
send host "quit"
waitstop host 30; waitstop j1 30
collect j1
