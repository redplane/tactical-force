#!/bin/bash
# P15ci.5 run b: a Zombie match with 9 bots on de_dust2_cz, 4 rounds: groups and camp spots in the countdown (screenshots of a group at its spot), arrival, the roles at its end
source /d/big-projects/hl-p15cg6/.tools/drv.sh
newrun ci5-b; MAXP=12
trap 'collect' EXIT
LOGF=$ROOT/dist/x64/engine.log
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 5" "tf_dev_zombie_countdown 25" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal"
sleep 15
for r in 1 2 3 4; do
  mark host
  send host "echo ===ROUND-$r" "tf_dev_round_restart"
  waitlog host "TFBOTZ groups serial" 40 || exit 1
  sleep 1
  send host "echo ===GROUPS-$r" "tf_test_botzombie human groups" "tf_test_botzombie human status"
  sleep 14
  if [ $r -le 2 ]; then
    send host "echo ===STATUS-$r" "tf_test_botzombie human status"
    sleep 2
    GL=$(grep "TFBOTZ group id=" $LOGF | grep -v "spot=-1" | tail -n 1)
    GID=$(echo "$GL" | sed -n 's/.*group id=\([0-9]*\) .*/\1/p'); YAW=$(echo "$GL" | sed -n 's/.*yaw=\([-0-9]*\)$/\1/p')
    ML=$(grep "TFBOTZTEST status bot=" $LOGF | tail -n 12 | grep "group=$GID " | grep "arrived=1" | head -n 1)
    POS=$(echo "$ML" | sed -n 's/.*pos=\([-0-9]*\),\([-0-9]*\),\([-0-9]*\) .*/\1 \2 \3/p')
    if [ -n "$POS" ] && [ -n "$YAW" ]; then
      set -- $POS; X=$1; Y=$2; Z=$3
      FX=$(python -c "import math;print(int($X+110*math.cos(math.radians($YAW))))"); FY=$(python -c "import math;print(int($Y+110*math.sin(math.radians($YAW))))")
      BACK=$(( (YAW + 180) % 360 ))
      echo "round $r group $GID member at $X $Y $Z yaw $YAW host at $FX $FY" >> $RUN/notes.txt
      send host "echo ===SHOT-$r" "tf_dev_setpos $FX $FY $Z $BACK 5"
      sleep 3
      send host "screenshot" "echo ===SHOT-$r-A"
      sleep 2
      send host "screenshot" "echo ===SHOT-$r-B"
      sleep 1
    else
      echo "round $r: no arrived member of a spot group (group=$GID yaw=$YAW)" >> $RUN/notes.txt
      sleep 6
    fi
  else
    sleep 9
  fi
  waitlog host "TFBOTZ countdown-end" 40 || exit 1
  sleep 1
  send host "echo ===END-$r" "tf_test_botzombie human arrived" "tf_test_botzombie human roles" "tf_test_botzombie human status"
  sleep 30
  send host "echo ===LIVE-$r" "tf_test_botzombie human roles" "tf_test_botzombie human status"
  sleep 3
done
send host "quit"
waitstop host 40
