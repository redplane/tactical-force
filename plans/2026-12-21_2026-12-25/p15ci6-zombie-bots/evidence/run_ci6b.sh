#!/bin/bash
# P15ci.6 run b: 9 bots, 4 of 10 zombies (the two first zombies and two made zombies): the swarm phase, one target group, the gather point out of its sight, the common rush; screenshots at the gather and at the rush
source /d/big-projects/hl-p15ci7/.tools/drv.sh
newrun ci6-b; MAXP=12
trap 'collect' EXIT
LOGF=$ROOT/dist/x64/engine.log
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 9" "tf_dev_zombie_countdown 10" "tf_dev_zombie_pick 2" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "notarget" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal"
sleep 12
mark host
send host "echo ===ROUND" "tf_dev_round_restart"
waitlog host "TFZOMBIE select living" 60 || exit 1
sleep 1
send host "tf_dev_zombie_make 5" "tf_dev_zombie_make 7" "tf_dev_zombie_make 9"
waitlog host "TFBOTZ swarm cycle" 20 || { send host "tf_test_botzombie zombie status" ; sleep 3; exit 1; }
sleep 2
SW=$(grep -a "TFBOTZ swarm cycle" $LOGF | tail -n 1)
echo "$SW" >> $RUN/notes.txt
GP=$(echo "$SW" | sed -n 's/.*gather-pos=\([-0-9]*\),\([-0-9]*\),\([-0-9]*\) .*/\1 \2 \3/p'); CP=$(echo "$SW" | sed -n 's/.*group-pos=\([-0-9]*\),\([-0-9]*\),\([-0-9]*\) .*/\1 \2 \3/p')
set -- $GP; GX=$1; GY=$2; GZ=$3; set -- $CP; CX=$1; CY=$2; CZ=$3
# the host stands 4 m behind the gather point (away from the group) and looks toward the group
read HX HY YAW <<< $(python -c "import math;dx=$GX-$CX;dy=$GY-$CY;l=math.hypot(dx,dy) or 1;print(int($GX+dx/l*160),int($GY+dy/l*160),int(math.degrees(math.atan2(-dy,-dx))%360))")
echo "host at $HX $HY $GZ yaw $YAW (gather $GX $GY $GZ group $CX $CY $CZ)" >> $RUN/notes.txt
send host "tf_dev_setpos $HX $HY $((GZ+40)) $YAW 0"
for i in 1 2 3 4 5 6 7 8 9 10; do
  sleep 3
  send host "echo ===POLL-$i" "tf_test_botzombie zombie status"
  if grep -a -q "TFBOTZ swarm-go" $LOGF && [ $i -ge 2 ]; then break; fi
done
send host "tf_test_botzombie zombie rushspread" "tf_test_botzombie zombie status" "screenshot" "echo ===SHOT-GO-A"
sleep 2
send host "screenshot" "echo ===SHOT-GO-B"
sleep 6
send host "echo ===AFTER" "tf_test_botzombie zombie status" "tf_test_botzombie zombie phase swarm"
sleep 3
send host "quit"
waitstop host 40
