#!/bin/bash
# usage: dump.sh <map>
source /d/big-projects/hl-botstuck/.tools/drv.sh
MAP=$1
newrun zr-dump-$MAP
boot host
launch_host
sleep 15
send host "tf_mode zombie" "sv_cheats 1" "map $MAP"
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "tf_test_zreach dump" "echo ===PWF-DONE"
sleep 6
send host "tf_dev_navmesh_rebuild"
sleep 60
send host "tf_test_zreach dump" "echo ===MESH-DONE"
sleep 8
send host "quit"
waitstop host 30
collect
