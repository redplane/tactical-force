#!/bin/bash
# P15ci.5c: the climb clip. One human bot at the foot of the cs_italy_cz west balcony sent to deck node 486 while the game runs at sys_timescale 0.15 and one screenshot is taken per frame
# (scripts\make-clip.py turns the pictures into the MP4). usage: run_clip.sh <name> "<camera x y z pitch yaw>" [frames]
source "$(dirname "$0")/../../../../.tools/drv.sh"
NAME=${1:-clip}; CAM=${2:--760 930 60 -15 216}; FR=${3:-420}
newrun $NAME; MAXP=12
trap 'collect' EXIT
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 60" "tf_dev_zombie_countdown 600" "map cs_italy_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "noclip" "tf_bot_add ct normal"
sleep 8
send host "tf_dev_round_restart"
waitlog host "TFBOTZ groups serial=[0-9]* bots=[1-9]" 60 || exit 1
sleep 3
send host "tf_dev_bot_place 2 -846 880 44 270" "tf_dev_navmesh_goto $CAM"
sleep 3
# per-frame screenshots: 30 frames = 1 s of game time at the 0.15 scale
{
  echo 'alias s "screenshot;wait"'
  echo 'alias s10 "s;s;s;s;s;s;s;s;s;s"'
  echo 'alias s30 "s10;s10;s10"'
  echo 'sys_timescale 0.15'
  echo 'tf_test_botzombie human goto 2 486'
  n=$((FR/30)); for i in $(seq 1 $n); do echo s30; done
  echo 'sys_timescale 1'
} > $TFDIR/clip_run.cfg
send host "exec clip_run.cfg"
sleep $((FR/4+20))
send host "sys_timescale 1" "echo ===STATUS" "tf_test_botzombie human status"
sleep 3
send host "quit"
waitstop host 60
