#!/bin/bash
# usage: shots.sh <run> <map> "<x y z pitch yaw>"...
source /d/big-projects/hl-botstuck/.tools/drv.sh
newrun $1; MAP=$2; shift 2
trap 'collect' EXIT
boot host
launch_host
sleep 12
send host "tf_mode zombie" "sv_cheats 1" "map $MAP"
waitlog host "level loaded" 240 || exit 1
sleep 10
for v in "$@"; do
  send host "tf_dev_navmesh_goto $v"
  sleep 3
  send host "screenshot"
  sleep 2
done
send host "quit"
waitstop host 30
