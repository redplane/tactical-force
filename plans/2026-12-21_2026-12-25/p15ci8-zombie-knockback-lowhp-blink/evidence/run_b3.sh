#!/bin/bash
# P15ci.8 run b2: blink screenshots. A human host 130 u from a hidden frozen zombie bot (first zombie, start health 5500) below 20 %, per weather plan, 12 screenshots each at jittered
# intervals (the blink is 2 Hz on client time: red and normal phases both show). Scenes: 1 original clear, 2 night clear, 3 night + light fog, 4 dusk rain, 5 original at exactly 20 % (no blink),
# 6 original, the host is a zombie (no blink), 7 night + dense fog
source "$(dirname "$0")/drv.sh"
newrun ci8-b3; MAXP=12
trap 'collect' EXIT
LOGF=$ROOT/dist/x64/engine.log
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 9" "tf_dev_zombie_countdown 8" "tf_dev_zombie_pick 2" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "notarget" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal"
send host "echo ===SELFTESTS" "tf_zombie_selftest" "echo ===SELFTESTS-DONE"
waitlog host "===SELFTESTS-DONE" 120
sleep 10
mark host
send host "echo ===ROUND" "tf_dev_round_restart"
waitlog host "TFZOMBIE select living" 60 || exit 1
sleep 1
send host "tf_test_botzombie zombie freezehumans" "tf_test_botzombie zombie hide 2" "tf_test_botzombie zombie freeze 2" "tf_test_botzombie zombie hurt 2 19" "tf_test_botzombie zombie status" "echo ===X"
sleep 3
L=$(grep -a "TFBOTZTEST zbot=2" $LOGF | tail -n 1)
P=$(echo "$L" | sed -n 's/.* pos=\([-0-9]*\),\([-0-9]*\),\([-0-9]*\)$/\1 \2 \3/p')
echo "zombie at $P" | tee -a $RUN/notes.txt
set -- $P; PX=$1; PY=$2; PZ=$3
shots() { local n=$1 i; for i in $(seq 1 $n); do echo "screenshot"; for w in $(seq 1 $(( (i*3)%7 + 2 ))); do echo wait; done; done; }
scene() {  # name weatherline hurtpct : 4 angles x 4 shots (screenshots 0-3 angle 0, 4-7 angle 90, 8-11 angle 180, 12-15 angle 270)
  send host "tf_dev_weather $2" "echo ===SCENE-$1"
  sleep 4
  local f A HX HY YAW; f=$( echo "tf_test_botzombie zombie hurt 2 $3" )
  for A in 0 90 180 270; do
    read HX HY YAW <<< $(python -c "import math;a=math.radians($A);print(int($PX+math.cos(a)*130),int($PY+math.sin(a)*130),int((math.degrees(a)+180)%360))")
    f="$f
tf_dev_setpos $HX $HY $PZ $YAW 0"
    f="$f
$(shots 4)"
  done
  send host "$f" "echo ===SHOTS-$1"
  sleep 4
  echo "scene $1 weather=[$2] hurt=$3" >> $RUN/notes.txt
}
ls $TFDIR/scrshots > $RUN/shots_start.txt
scene 1-original-clear "original clear none" 19
scene 2-night-clear "night clear none" 19

scene 4-dusk-rain "dusk rain none" 19

scene 7-night-densefog "night clear dense" 19
send host "quit"
waitstop host 40
