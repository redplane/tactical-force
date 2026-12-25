#!/bin/bash
# P15ci.5c: the climb. A long countdown (no zombie yet), 4 human bots put at the foot of the cs_italy_cz west balcony (the barrel, the moulding, the deck lip) and sent to the deck nodes.
# usage: run_climb.sh <name> [shots]      shots=1: host camera screenshots from the street and the deck during the climb
source "$(dirname "$0")/../../../../.tools/drv.sh"
NAME=${1:-climb}; SHOTS=${2:-0}
newrun $NAME; MAXP=12
trap 'collect' EXIT
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 60" "tf_dev_zombie_countdown 90" "map cs_italy_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 10
mark host
send host "echo ===ROUND" "tf_dev_round_restart"
waitlog host "TFBOTZ groups serial=[0-9]* bots=[1-9]" 60 || exit 1
sleep 2
mark host
# one bot at a time (the walk to the foot of the barrel is the group's staggered arrival in a real round), 12 s apart
i=0
NODES=(${NODES:-486 487 488 489})
for b in 2 3 4 5; do
  node=${NODES[$i]}
  send host "tf_dev_bot_place $b -846 880 44 270" "tf_test_botzombie human goto $b $node"
  sleep 12
  i=$((i+1))
done
if [ "$SHOTS" = 1 ]; then
  # the host as a noclip camera: from the street below, on the deck, and beside bots
  send host "noclip" "tf_dev_navmesh_goto -1000 1010 60 -25 -90"
  sleep 3; send host "screenshot"; sleep 2
  send host "tf_dev_navmesh_goto -900 1000 120 -15 -100"
  sleep 3; send host "screenshot"; sleep 2
  send host "tf_dev_navmesh_goto -700 700 240 12 180"
  sleep 3; send host "screenshot"; sleep 2
  send host "tf_dev_bot_cam 2 140 40"
  sleep 3; send host "screenshot"; sleep 2
  send host "tf_dev_bot_cam 4 160 40"
  sleep 3; send host "screenshot"; sleep 2
else
  sleep 30
fi
send host "echo ===STATUS" "tf_test_botzombie human status"
sleep 3
send host "quit"
waitstop host 40
