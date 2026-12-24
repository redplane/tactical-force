#!/bin/bash
# usage: linkz.sh <run> <trials> "<chain1>" "<chain2>" ...   (slot 2 is a zombie bot)
source /d/big-projects/hl-botstuck/.tools/drv2.sh
newrun $1; N=$2; shift 2
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 60" "tf_dev_zombie_countdown 5" "tf_dev_zombie_pick 2" "map ${MAP:-cs_italy_cz}"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "notarget" "tf_bot_debug 1" "tf_bot_add t normal" "tf_bot_add t normal"
sleep 8
send host "echo ===ROUND" "tf_dev_round_restart"
waitlog host "TFZOMBIE select living" 60 || exit 1
sleep 8
send host "tf_dev_zombie_make 2" "tf_dev_zombie_make 3" "tf_test_botzombie zombie force 0"
sleep 3
for CH in "$@"; do
 for t in $(seq 1 $N); do
  mark host
  send host "tf_dev_setpos -1400 -1400 60" "tf_test_botreroute link 2 $CH"
  waitlog host "TFREROUTETEST link" 40
  tail -n +$((${MARK[host]}+1)) $(logof host) | grep -a -h "TFREROUTETEST link" | head -1 | sed "s/^/$CH: /"
  sleep 1
 done
done
send host "quit"
waitstop host 30
collect
