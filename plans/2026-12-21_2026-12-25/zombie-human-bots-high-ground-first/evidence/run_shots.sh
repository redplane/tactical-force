#!/bin/bash
# usage: run_shots.sh <run> <map> "<x y z pitch yaw>"...   (the host as a noclip camera, one screenshot per view)
source "$(dirname "$0")/../../../../.tools/drv.sh"
newrun $1; MAP=$2; shift 2
trap 'collect' EXIT
boot host "tf_mode zombie" "map $MAP"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 10
send host "sv_cheats 1" "noclip" "god"
sleep 2
for v in "$@"; do
  send host "tf_dev_navmesh_goto $v"
  sleep 3
  send host "screenshot"
  sleep 2
done
send host "quit"
waitstop host 30
