#!/bin/bash
source /d/big-projects/hl-botstuck/.tools/drv.sh
LIST=("366 367 368 360" "430 431 429" "278 470 468" "473 468 467" "75 76 451" "173 172 461" "279 278 356" "277 356 466" "97 444 445" "426 429 427" "220 221 396")
[ -n "$ABLIST" ] && IFS='|' read -ra LIST <<< "$ABLIST"
newrun $1
boot host "tf_bot_debug 1"
launch_host
sleep 20
send host "map de_dust2_cz"
sleep 45
send host "sv_cheats 1" "tf_bot_debug 1" "god" "notarget" "mp_freezetime 0" "tf_bot_add t normal"
sleep 5
send host "tf_dev_round_restart"
sleep 15
for legacy in ${LEGS:-1 0 1 0}; do
send host "tf_test_botreroute legacy $legacy"
sleep 1
for l in "${LIST[@]}"; do
  ARGS="$l"
  mark host
  send host "tf_test_botreroute link 2 $ARGS"
  waitlog host "TFREROUTETEST link" 40
  echo "legacy=$legacy $ARGS: $(grep -h 'TFREROUTETEST link' $(logof host) | tail -1 | cut -c1-200) stuck=$(tail -n +$((${MARK[host]}+1)) $(logof host) | grep -c 'TFBOT stuck')"
  sleep 1
done
done
send host "tf_bot_selftest" "tf_nav_selftest" "tf_navmesh_selftest"
sleep 15
send host "quit"
waitstop host 30
collect
