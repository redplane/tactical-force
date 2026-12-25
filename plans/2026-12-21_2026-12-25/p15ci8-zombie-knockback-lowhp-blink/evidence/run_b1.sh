#!/bin/bash
# find a camera angle: host human 130 u from a hidden frozen zombie bot at 19 %, four angles
source /d/big-projects/hl/.claude/worktrees/agent-af9a3bd3c12fbcbab/.tools/drv.sh
newrun ci8-b1; MAXP=12
trap 'collect' EXIT
LOGF=$ROOT/dist/x64/engine.log
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 9" "tf_dev_zombie_countdown 8" "tf_dev_zombie_pick 2" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "notarget" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal"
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
for A in 0 90 180 270; do
  read HX HY YAW <<< $(python -c "import math;a=math.radians($A);print(int($PX+math.cos(a)*130),int($PY+math.sin(a)*130),int((math.degrees(a)+180)%360))")
  send host "tf_dev_setpos $HX $HY $PZ $YAW 0" "echo ===POS-$A"
  sleep 1.5
  send host "screenshot" "echo ===SHOT-$A"
  sleep 1.5
done
send host "quit"
waitstop host 40
