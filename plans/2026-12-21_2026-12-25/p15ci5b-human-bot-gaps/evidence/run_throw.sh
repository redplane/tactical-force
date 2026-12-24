#!/bin/bash
# P15ci.5b gap 1: human bots throw at zombies. A Zombie match on de_dust2_cz with 9 bots; a zombie is stood (frozen) at 10 to 13 m in front of a human bot with grenades
# (tf_dev_bot_throwwill 1: the roll is won, everything else is the real rules), then the same zombie runs (a flashbang), then a natural phase (no forcing). usage: run_throw.sh <name>
source /d/big-projects/hl-p15cg6/.tools/drv.sh
NAME=${1:-throw}
newrun $NAME; MAXP=12
trap 'collect' EXIT
LOGF=$ROOT/dist/x64/engine.log
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 5" "tf_dev_zombie_countdown 8" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 12
mark host
send host "echo ===ROUND" "tf_dev_zombie_pick 2" "tf_dev_round_restart"
waitlog host "TFZOMBIE select living" 60 || exit 1
sleep 1
send host "tf_dev_bot_pause 1" "echo ===STATUS" "tf_test_botzombie human status"
waitlog host "TFBOTZTEST status bot=" 20 || exit 1
sleep 2
LST=$(tail -n 40 $LOGF | grep "TFBOTZTEST status bot=" | grep -v "bot=2 ")
for k in 1 2 3; do
  B=$(echo "$LST" | sed -n "${k}p" | sed -n 's/.*status bot=\([0-9]*\) .*/\1/p')
  [ -z "$B" ] && continue
  echo "bot B$k=$B" >> $RUN/notes.txt
  send host "echo ===STAND-$k" "tf_dev_bot_throwwill 1" "tf_test_botzombie human place $B 2 11" "tf_dev_bot_pause 0"
  sleep 9
  send host "echo ===STAND-$k-AFTER" "tf_dev_bot_pause 0"
  sleep 3
  send host "tf_dev_bot_pause 1"
  sleep 1
done
send host "tf_dev_bot_throwwill -1" "tf_dev_bot_pause 0" "echo ===NATURAL"
sleep 60
send host "quit"
waitstop host 40
