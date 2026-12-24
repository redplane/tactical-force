#!/bin/bash
# P15ci.5 run d: one human bot against a frozen zombie 12 m ahead: alone (burst / semi, a grenade throw), grouped (two mates beside it: full auto), a mate next to the zombie (the grenade guard)
source /d/big-projects/hl-p15cg6/.tools/drv.sh
newrun ci5-d; MAXP=12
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
mark host
send host "tf_dev_bot_pause 1" "echo ===STATUS" "tf_test_botzombie human status"
waitlog host "TFBOTZTEST status bot=" 20 || exit 1
sleep 2
LST=$(tail -n +$(( ${MARK[host]} + 1 )) $LOGF | grep "TFBOTZTEST status bot=" | grep -v "bot=2 ")
B=$(echo "$LST" | grep "weapon=rifle" | head -n 1 | sed -n 's/.*status bot=\([0-9]*\) .*/\1/p')
if [ -z "$B" ]; then B=$(echo "$LST" | head -n 1 | sed -n 's/.*status bot=\([0-9]*\) .*/\1/p'); fi
M=$(echo "$LST" | grep -v "bot=$B " | head -n 2 | sed -n 's/.*status bot=\([0-9]*\) .*/\1/p' | tr '\n' ' ')
set -- $M; M1=$1; M2=$2
echo "bot B=$B mates M1=$M1 M2=$M2 zombie Z=2" >> $RUN/notes.txt
send host "echo ===ALONE" "tf_dev_bot_throwwill 1" "tf_test_botzombie human place $B 2 12" "tf_dev_bot_pause 0"
sleep 6
for d in 9 15 20; do
  send host "echo ===PLACE-$d" "tf_test_botzombie human place $B 2 $d"
  sleep 4
done
send host "echo ===ALONE-CHECK" "tf_test_botzombie human mode $B" "tf_test_botzombie human status"
sleep 1
send host "echo ===GROUPED" "tf_test_botzombie human huddle $B $M1 $M2"
sleep 9
send host "echo ===GROUPED-CHECK" "tf_test_botzombie human mode $B" "tf_test_botzombie human status"
sleep 1
send host "echo ===GUARD" "tf_test_botzombie human beside $M1 2 2"
sleep 9
send host "echo ===GUARD-CHECK" "tf_test_botzombie human status"
sleep 2
send host "quit"
waitstop host 40
