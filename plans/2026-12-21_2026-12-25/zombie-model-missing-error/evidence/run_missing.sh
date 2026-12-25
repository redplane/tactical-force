#!/bin/bash
# Task B: a Zombie match with the zombie files present or hidden (a scratch dist: D:\big-projects\hl-botstuck, never the human's).
# usage: run_missing.sh <name> <none|model|hand> [map]
source /d/big-projects/hl-botstuck/.tools/drv.sh
NAME=${1:-m}; HIDE=${2:-none}; MAP=${3:-de_dust2_cz}
T=$ROOT/dist/x64/tactical-force
MODEL=$T/models/player/zombie/zombie.mdl
HAND=$T/models/weapons/zombie-classic/v_zombie-classic.mdl
restore() { [ -f $MODEL.hidden ] && mv $MODEL.hidden $MODEL; [ -f $HAND.hidden ] && mv $HAND.hidden $HAND; }
trap 'restore; collect' EXIT
[ "$HIDE" = model ] && mv $MODEL $MODEL.hidden
[ "$HIDE" = hand ] && mv $HAND $HAND.hidden
newrun $NAME; MAXP=12
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 5" "map $MAP"
launch_host
waitlog host "level loaded" 240 || exit 1
if [ "$HIDE" != none ]; then
  # the notice comes 4 s after the host is first seen: a screenshot right after it shows the chat and the centre text
  waitlog host "TFZOMBIE error-shown" 60 || exit 1
  sleep 1
  send host "screenshot"
  sleep 3
fi
sleep 8
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 12
mark host
send host "echo ===CHECK" "tf_test_zombie match" "tf_zombie_selftest" "echo ===CHECK-DONE"
waitlog host "===CHECK-DONE" 60 || exit 1
sleep 3
send host "screenshot"
sleep 25
send host "screenshot" "echo ===LATE"
sleep 30
send host "quit"
waitstop host 40
