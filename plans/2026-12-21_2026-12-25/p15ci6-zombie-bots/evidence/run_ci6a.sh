#!/bin/bash
# P15ci.6 run a: a Zombie match with 6 bots (7 living players: one first zombie) on de_dust2_cz (surprise phase), the host a zombie that stands still and the human bots standing still (they see and aim, they never walk): the phase, the isolated-human target,
# the silent stalk, the rush; a screenshot of a stalker; then the self-tests
source /d/big-projects/hl-p15ci7/.tools/drv.sh
newrun ci6-a; MAXP=12
trap 'collect' EXIT
LOGF=$ROOT/dist/x64/engine.log
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 9" "tf_dev_zombie_countdown 10" "tf_dev_zombie_pick 2" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "notarget" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 12
mark host
send host "echo ===ROUND" "tf_dev_round_restart"
waitlog host "TFZOMBIE select living" 60 || exit 1
sleep 1
send host "tf_dev_zombie_make 1" "tf_test_botzombie zombie freezehumans"
SHOT=0
for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
  sleep 3
  send host "echo ===POLL-$i" "tf_test_botzombie zombie status" "tf_test_botzombie zombie phase"
  sleep 1
  L=$(grep -a "TFBOTZTEST zbot=" $LOGF | tail -n 12 | grep -a "state=stalk" | head -n 1)
  if [ -n "$L" ] && [ $SHOT -lt 2 ]; then
    P=$(echo "$L" | sed -n 's/.* pos=\([-0-9]*\),\([-0-9]*\),\([-0-9]*\)$/\1 \2 \3/p'); T=$(echo "$L" | sed -n 's/.* tpos=\([-0-9]*\),\([-0-9]*\),\([-0-9]*\) .*/\1 \2 \3/p')
    if [ -n "$P" ] && [ -n "$T" ]; then
      set -- $P; PX=$1; PY=$2; PZ=$3; set -- $T; TX=$1; TY=$2
      read HX HY YAW <<< $(python -c "import math;dx=$TX-$PX;dy=$TY-$PY;l=math.hypot(dx,dy) or 1;print(int($PX-dx/l*130+dy/l*60),int($PY-dy/l*130-dx/l*60),int(math.degrees(math.atan2(dy,dx))%360))")
      echo "stalker at $P target at $T host at $HX $HY yaw $YAW :: $L" >> $RUN/notes.txt
      send host "tf_dev_setpos $HX $HY $((PZ+36)) $YAW 0"
      sleep 1
      send host "screenshot" "echo ===SHOT-STALK-$SHOT"
      SHOT=$((SHOT+1))
    fi
  fi
done
send host "echo ===END" "tf_test_botzombie zombie status" "tf_test_botzombie zombie phase" "tf_test_botzombie zombie skill 0"
sleep 3
send host "echo ===SELFTESTS" "tf_bot_selftest" "tf_zombie_selftest" "tf_navmesh_selftest" "echo ===SELFTESTS-DONE"
waitlog host "===SELFTESTS-DONE" 120
sleep 2
send host "quit"
waitstop host 40
