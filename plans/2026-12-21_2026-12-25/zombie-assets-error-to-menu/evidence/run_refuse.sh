#!/bin/bash
# Zombie assets error -> menu: a Zombie match with the files present or hidden (scratch dist D:\big-projects\hl-botstuck, never the human's).
# usage: run_refuse.sh <name> <none|model|hand|both> [map] [path: map|changelevel]
source /d/big-projects/hl-botstuck/.tools/drv.sh
NAME=${1:-m}; HIDE=${2:-none}; MAP=${3:-de_dust2_cz}; HOW=${4:-map}
T=$ROOT/dist/x64/tactical-force
MODEL=$T/models/player/zombie/zombie.mdl
HAND=$T/models/weapons/zombie-classic/v_zombie-classic.mdl
restore() { [ -f $MODEL.hidden ] && mv $MODEL.hidden $MODEL; [ -f $HAND.hidden ] && mv $HAND.hidden $HAND; }
trap 'restore; collect' EXIT
{ [ "$HIDE" = model ] || [ "$HIDE" = both ]; } && mv $MODEL $MODEL.hidden
{ [ "$HIDE" = hand ] || [ "$HIDE" = both ]; } && mv $HAND $HAND.hidden
newrun $NAME; MAXP=12
if [ "$HOW" = changelevel ]; then
  boot host "tf_mode classic" "setinfo _tfteam 1" "mp_roundtime 5" "map $MAP"
else
  boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 5" "map $MAP"
fi
launch_host
waitlog host "level loaded" 240 || exit 1
if [ "$HOW" = changelevel ]; then
  sleep 10
  send host "tf_mode zombie" "changelevel de_dust2_cz"
  sleep 5
fi
if [ "$HIDE" != none ]; then
  waitlog host "server-error shown" 90 || exit 1
  sleep 3
  send host "screenshot" "echo ===MENU-ALIVE"
  waitlog host "===MENU-ALIVE" 30
  sleep 3
  tasklist //FI "IMAGENAME eq xash3d.exe" 2>/dev/null | grep -c xash3d | sed 's/^/process-count: /'
  # the menu is usable: a normal game play starts again from it
  send host "tf_mode classic" "map $MAP"
  waitlog host "TFGAMERULES.*mode=bomb-defuse" 120
  sleep 10
  send host "echo ===BACK-IN-GAME" "screenshot"
  sleep 4
else
  sleep 15
  send host "echo ===CHECK" "tf_test_zombie match" "tf_zombie_selftest" "echo ===CHECK-DONE"
  waitlog host "===CHECK-DONE" 60
  sleep 3
fi
send host "quit"
waitstop host 40
