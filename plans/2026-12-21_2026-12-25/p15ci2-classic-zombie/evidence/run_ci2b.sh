#!/bin/bash
# P15ci.2 run b: speed (real movement), screenshots, death, next round
source /d/big-projects/hl-p15cg6/.tools/drv.sh
newrun ci2-b; MAXP=6
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 9" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 10
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 12
send host "tf_dev_bot_pause 1" "tf_dev_setpos 200 2284 -88 0 0" "tf_dev_bot_place 2 330 2255 -88 180" "tf_dev_bot_place 3 330 2315 -88 180"
sleep 4
send host "echo ===HUMAN-LOOK" "screenshot"
sleep 3
send host "tf_dev_zombie_make 1" "tf_dev_zombie_make 2" "tf_dev_zombie_make 3 1200"
sleep 3
send host "echo ===SPEED-STILL" "tf_test_zombie speed" "tf_dev_setpos 170 2284 -88 0 0" "echo ===FIRSTPERSON" "screenshot"
sleep 3
send host "tf_dev_setpos 300 2420 -88 270 0" "echo ===SIDE-ZOMBIES" "screenshot"
sleep 3
send host "tf_dev_setpos 450 2285 -88 180 0" "echo ===FRONT-ZOMBIES" "screenshot"
sleep 3
send host "tf_dev_bot_pause 0" "tf_dev_zombie_make 1" "tf_dev_speed_log 0.25" "tf_dev_setpos 256 2464 -88 270 0"
sleep 3
send host "echo ===RUN" "+forward"
sleep 3.5
send host "-forward" "echo ===RUN-DONE"
sleep 2
send host "tf_dev_setpos 256 2464 -88 270 0" "echo ===WALK" "+speed" "+forward"
sleep 3.5
send host "-forward" "-speed" "echo ===WALK-DONE"
sleep 2
send host "tf_dev_setpos 256 2464 -88 270 0" "echo ===CROUCH" "+duck" "+forward"
sleep 3.5
send host "-forward" "-duck" "echo ===CROUCH-DONE"
sleep 2
send host "tf_dev_speed_log 0" "tf_dev_bot_pause 1" "tf_dev_setpos 200 2284 -88 0 0" "echo ===HUD" "screenshot"
sleep 3
send host "echo ===KILL-ZOMBIE" "tf_dev_kill 2"
sleep 4
send host "tf_dev_setpos 330 2420 -88 270 0" "echo ===CORPSE" "screenshot"
sleep 3
send host "tf_dev_setpos 200 2284 -88 0 0" "tf_dev_round_time 3" "echo ===ROUND-CLOCK"
sleep 14
send host "echo ===NEXT-ROUND" "tf_test_zombie zombify 1" "screenshot" "echo ===NEXT-ROUND-DONE"
sleep 4
send host "quit"
waitstop host 40
collect
