#!/bin/bash
# P15ci.3 addendum run e: a joiner after the first zombies are picked, with SEVERAL living humans (host, j1, two human-side bots; the picked zombie is bot 3).
# host + j1 are real humans in the round (j1 joined before the selection); j2 connects after TFZOMBIE select.
source /d/big-projects/hl-p15ci7/.tools/drv.sh
newrun ci3-e; MAXP=8
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 9" "tf_dev_zombie_countdown 14" "tf_dev_zombie_pick 3" "map de_dust2_cz"
boot j1 "setinfo _tfteam 2" "cl_showerror 1"
boot j2 "setinfo _tfteam 2" "cl_showerror 1"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
launch_j j1 27116
send j1 "connect 127.0.0.1:27115"
waitlog host "TFTEAM join player=2" 150 || exit 1
sleep 6
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 8
mark host
send host "echo ===R1" "tf_dev_round_restart"
waitlog host "TFZOMBIE select living=" 60 || exit 1
mark host
sleep 1
send host "tf_dev_bot_pause 1" "echo ===BEFORE-JOIN" "tf_test_zombie round"
launch_j j2 27117
send j2 "connect 127.0.0.1:27115"
waitlog host "TFTEAM join player=7" 150 || waitlog host "late-join player" 5
sleep 6
send host "echo ===AFTER-JOIN" "tf_test_zombie round" "status"
sleep 3
send j2 "screenshot" "echo ===J2-WAITING"
sleep 5
send j2 "+showscores" "echo ===J2-SCORES-ON"
sleep 3
send j2 "screenshot"
sleep 5
send j2 "-showscores"
# where the waiting joiner was spawned (then put to wait): look at that spot from above and from the side, nothing may stand there
SPOT=$(grep -a "TFZOMBIE spawn player=7 side" $ROOT/dist/x64/engine.log | tail -1 | sed -E 's/.*origin=\(([-0-9]+) ([-0-9]+) ([-0-9]+)\).*/\1 \2 \3/')
set -- $SPOT; SX=$1; SY=$2; SZ=$3
echo "spawn spot of the waiting joiner: $SPOT"
send host "tf_dev_setpos $SX $SY $((SZ+100)) 89 0" "echo ===SPAWN-SPOT-ABOVE"
sleep 4
send host "screenshot"
sleep 5
send host "tf_dev_setpos $((SX-90)) $SY $((SZ+10)) 0 0" "echo ===SPAWN-SPOT-SIDE"
sleep 4
send host "screenshot"
sleep 5
send host "+showscores" "echo ===HOST-SCORES-ON"
sleep 3
send host "screenshot"
sleep 5
send host "-showscores" "tf_test_zombie round"
sleep 3
send host "tf_dev_round_time 3" "echo ===ROUND-CLOCK"
waitlog host "TFROUND end" 90 || true
sleep 3
mark host
waitlog host "TFROUND live" 60 || true
sleep 5
send host "echo ===NEXT-ROUND" "tf_test_zombie round" "tf_test_zombie look" "screenshot" "echo ===NEXT-ROUND-DONE"
sleep 5
send j2 "screenshot" "echo ===J2-NEXT"
sleep 6
send j2 "quit"
send j1 "quit"
sleep 2
send host "quit"
waitstop host 40
collect j1 j2
