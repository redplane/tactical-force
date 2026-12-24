#!/bin/bash
# P15ci.5b gap 1: screenshots of a human bot throwing a frag at a zombie 11 m ahead (the host stands behind-right of the bot, looking at the zombie), then the burst.
source /d/big-projects/hl-p15cg6/.tools/drv.sh
NAME=${1:-shot}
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
LST=$(tail -n 40 $LOGF | grep "TFBOTZTEST status bot=")
B=$(echo "$LST" | grep -v "bot=2 " | head -n 1 | sed -n 's/.*status bot=\([0-9]*\) .*/\1/p')
mark host
send host "echo ===PLACE" "tf_dev_bot_throwwill 1" "tf_test_botzombie human status" "tf_test_botzombie human place $B 2 11" "tf_dev_bot_pause 0"
waitlog host "TFBOT throw-plan slot=$B kind=frag why=zombie" 25 || { send host "quit"; waitstop host 40; exit 1; }
LST=$(tail -n 400 $LOGF | grep "TFBOTZTEST status bot=")
BP=$(echo "$LST" | grep "status bot=$B " | tail -n 1 | sed -n 's/.*pos=\([-0-9]*\),\([-0-9]*\),\([-0-9]*\) .*/\1 \2 \3/p')
ZP=$(tail -n 400 $LOGF | grep "TFBOT throw-plan slot=$B kind=frag why=zombie" | tail -n 1 | sed -n 's/.*land=(\([-0-9]*\) \([-0-9]*\) \([-0-9]*\)).*/\1 \2 \3/p')
echo "bot $B at $BP zombie / landing at $ZP" >> $RUN/notes.txt
set -- $BP; BX=$1; BY=$2; BZ=$3; set -- $ZP; ZX=$1; ZY=$2
YAW=$(python -c "import math;print(int(math.degrees(math.atan2($ZY-$BY,$ZX-$BX))))")
HX=$(python -c "import math;a=math.radians($YAW);print(int($BX-120*math.cos(a)+70*math.sin(a)))"); HY=$(python -c "import math;a=math.radians($YAW);print(int($BY-120*math.sin(a)-70*math.cos(a)))")
send host "echo ===SHOTS" "tf_dev_setpos $HX $HY $(( BZ + 40 )) $YAW 5" "tf_dev_bot_pause 0"
mark host
waitlog host "TFBOT throw slot=$B kind=frag result=thrown" 20
sleep 2.6
for k in 1 2 3 4 5 6 7 8; do
  send host "screenshot" "echo ===SHOT-$k"
  sleep 0.45
done
sleep 3
send host "quit"
waitstop host 40
