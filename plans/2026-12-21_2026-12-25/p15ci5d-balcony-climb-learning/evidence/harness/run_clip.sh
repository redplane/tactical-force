#!/bin/bash
# a clip of four human bots climbing the cs_italy_cz barrel one after the other (engine screenshots at sys_timescale 0.15), plus stills
# usage: run_clip.sh <name> <frames in s30 blocks>
source "$(dirname "$0")/drv.sh"
NAME=$1; BLOCKS=${2:-40}
newrun $NAME; MAXP=12
trap 'collect' EXIT
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 60" "tf_dev_zombie_countdown 600" "map cs_italy_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god noclip" "tf_bot_add ct normal" "tf_bot_add ct normal" "tf_bot_add ct normal" "tf_bot_add ct normal"
sleep 10
mark host
send host "tf_dev_round_restart"
waitlog host "TFBOTZ groups serial=[0-9]* bots=[1-9]" 60 || exit 1
sleep 2
{
  echo 'alias s "screenshot;wait"'
  echo 'alias s10 "s;s;s;s;s;s;s;s;s;s"'
  echo 'alias s30 "s10;s10;s10"'
  echo 'tf_dev_bot_place 2 -783 990 36 270'
  echo 'tf_dev_bot_place 3 -890 1060 44 270'
  echo 'tf_dev_bot_place 4 -760 1000 36 240'
  echo 'tf_dev_bot_place 5 -850 1100 36 270'
  echo 'tf_nav_show 0'; echo 'tf_dev_navmesh_goto -706 950 118 18 212'
  echo 'tf_test_botzombie human goto 2 486'
  echo 'tf_test_botzombie human goto 3 489'
  echo 'tf_test_botzombie human goto 4 487'
  echo 'tf_test_botzombie human goto 5 488'
  echo 'sys_timescale 0.15'
  for i in $(seq 1 $BLOCKS); do echo s30; done
  echo 'sys_timescale 1'
  echo 'echo ===CLIP-END'
} > $TFDIR/clip_run.cfg
send host "exec clip_run.cfg"
waitlog host "===CLIP-END" 1500
sleep 2
send host "tf_test_botzombie human status"
sleep 2
send host "quit"
waitstop host 40
