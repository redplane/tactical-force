#!/bin/bash
# P15ci.5 run c: the drift (a neutral bot infected in 2 rounds is defensive in the next), back away from a frozen zombie placed 6 m ahead, the fire mode check, the direct drift test
source /d/big-projects/hl-p15cg6/.tools/drv.sh
newrun ci5-c; MAXP=12
trap 'collect' EXIT
LOGF=$ROOT/dist/x64/engine.log
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 5" "tf_dev_zombie_countdown 8" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 12
send host "echo ===ROUND-0" "tf_dev_round_restart"
sleep 5
send host "echo ===STATUS-0" "tf_test_botzombie human status"
sleep 2
N=$(grep "TFBOTZTEST status bot=" $LOGF | tail -n 12 | grep "base=neutral" | head -n 1 | sed -n 's/.*status bot=\([0-9]*\) .*/\1/p')
M=$(grep "TFBOTZTEST status bot=" $LOGF | tail -n 12 | grep -v "bot=$N " | head -n 1 | sed -n 's/.*status bot=\([0-9]*\) .*/\1/p')
if [ -z "$N" ]; then N=3; fi
P=2; if [ $N -eq 2 ]; then P=3; fi
if [ -z "$M" ] || [ "$M" -eq "$P" ]; then M=4; if [ $N -eq 4 ]; then M=5; fi; fi
echo "neutral bot N=$N second neutral M=$M forced first zombie P=$P" >> $RUN/notes.txt
sleep 6
send host "echo ===DIRECT-DRIFT" "tf_test_botzombie human drift ${M:-$N}"
sleep 1
# rounds until the bot N counts 2 infected rounds (a round where N is a first zombie does not count; the next one is tried)
for r in 1 2 3 4 5 6; do
  K=$(grep -c "TFBOTZ infected bot=$N " $LOGF)
  if [ "$K" -ge 2 ]; then break; fi
  mark host
  send host "echo ===ROUND-$r" "tf_dev_zombie_pick $P" "tf_dev_round_restart"
  waitlog host "TFZOMBIE select living" 60 || exit 1
  send host "echo ===INFECT-$r" "tf_test_botzombie human infect $N"
  sleep 4
  send host "tf_test_botzombie human status"
  sleep 3
done
mark host
send host "echo ===ROUND-DRIFT" "tf_dev_zombie_pick $P" "tf_dev_round_restart"
waitlog host "TFBOTZ groups serial" 40 || exit 1
sleep 2
send host "echo ===STATUS-DRIFT-COUNTDOWN" "tf_test_botzombie human status"
waitlog host "TFZOMBIE select living" 60 || exit 1
sleep 1
mark host
send host "tf_test_botzombie human freeze" "tf_dev_bot_pause 1" "echo ===STATUS-LIVE" "tf_test_botzombie human status"
waitlog host "TFBOTZTEST status bot=" 20 || exit 1
sleep 2
LST=$(tail -n +$(( ${MARK[host]} + 1 )) $LOGF | grep "TFBOTZTEST status bot=" | grep -v "bot=$N \|bot=$P ")
B=$(echo "$LST" | grep "weapon=rifle\|weapon=smg" | head -n 1 | sed -n 's/.*status bot=\([0-9]*\) .*/\1/p')
if [ -z "$B" ]; then B=$(echo "$LST" | head -n 1 | sed -n 's/.*status bot=\([0-9]*\) .*/\1/p'); fi
echo "backaway bot B=$B zombie P=$P" >> $RUN/notes.txt
send host "echo ===PLACE" "tf_test_botzombie human place $B $P 6" "tf_dev_bot_pause 0"
sleep 7
send host "echo ===BACKAWAY" "tf_test_botzombie human backaway $B $P" "tf_test_botzombie human status" "tf_test_botzombie human mode $B"
sleep 3
send host "quit"
waitstop host 40
