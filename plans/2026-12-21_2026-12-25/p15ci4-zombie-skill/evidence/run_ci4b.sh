#!/bin/bash
# P15ci.4 run b: the skill with the real T key on the host zombie (speed log 250 -> 275 -> 250), HUD, refusals, a bot zombie through TryUseSkill, a human's T
source /d/big-projects/hl-p15cg6/.tools/drv.sh
newrun ci4-b; MAXP=8
trap 'collect' EXIT
TP="tf_dev_setpos 256 2464 -88 270 0"
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 9" "tf_dev_zombie_countdown 6" "tf_dev_zombie_pick 1" "tf_dev_speed_log 0.5" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal"
sleep 12
send host "tf_dev_bot_pause 1" "tf_dev_round_restart"
sleep 2
mark host
waitlog host "TFZOMBIE select living" 60 || exit 1
sleep 3
send host "echo ===SETUP" "tf_dev_zombie_make 3" "$TP"
sleep 2
send host "echo ===BEFORE" "tf_test_zombie speed" "+forward"
sleep 1.5
send host "$TP"
sleep 1.5
mark host
send host "echo ===PRESS-T" "switch_fire_mode" "tf_test_zombie skill arm 3"
P=$(date +%s)
sleep 1.2
send host "screenshot" "echo ===ACTIVE-SHOT"
sleep 1.2
send host "$TP" "echo ===BOT-CHECK-ACTIVE" "tf_test_zombie skill check 3" "tf_test_zombie speed"
sleep 2.5
send host "$TP"
sleep 2.5
send host "$TP"
sleep 2
send host "$TP"
sleep 1.8
send host "echo ===AFTER-10S" "tf_test_zombie skill check 3"
sleep 1.5
send host "$TP"
sleep 1.5
send host "screenshot" "echo ===COOLDOWN-SHOT"
sleep 1.5
send host "$TP"
sleep 1.5
send host "echo ===PRESS-IN-COOLDOWN" "switch_fire_mode"
sleep 0.5
send host "screenshot" "echo ===CUE-SHOT"
sleep 1
send host "-forward" "echo ===BOT-CHECK-COOLDOWN" "tf_test_zombie skill check 3"
while [ $(( $(date +%s) - P )) -lt 34 ]; do sleep 1; done
send host "echo ===READY" "tf_test_zombie skill check 3" "screenshot" "echo ===READY-SHOT"
sleep 2
send host "echo ===LOW" "tf_test_zombie skill low 1" "screenshot" "echo ===LOW-SHOT" "tf_test_zombie skill low 3"
sleep 3
send host "echo ===HUMAN-T" "tf_dev_zombie_human 1" "give weapon_ak47" "echo ===T-ON-HUMAN" "switch_fire_mode"
sleep 3
send host "echo ===DONE" "tf_test_zombie speed"
sleep 3
send host "quit"
waitstop host 40
