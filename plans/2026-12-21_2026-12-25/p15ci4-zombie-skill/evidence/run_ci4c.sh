#!/bin/bash
# P15ci.4 run c: a human's T still switches the fire mode of his rifle (no skill line), reset by Humanize and by death, the skill before the selection / in the countdown
source /d/big-projects/hl-p15cg6/.tools/drv.sh
newrun ci4-c; MAXP=8
trap 'collect' EXIT
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 9" "tf_dev_zombie_countdown 25" "tf_dev_zombie_pick 2" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal"
sleep 8
send host "tf_dev_bot_pause 1" "tf_dev_round_restart"
sleep 2
mark host
send host "echo ===COUNTDOWN" "tf_dev_zombie_make 4" "tf_dev_zombie_skill 4" "echo ===COUNTDOWN-DONE"
waitlog host "===COUNTDOWN-DONE" 30 || exit 1
waitlog host "TFZOMBIE select living" 60 || exit 1
sleep 3
send host "echo ===HUMAN-T" "give weapon_ak47" "echo ===GAVE"
sleep 1
send host "weapon_ak47"
sleep 3
send host "echo ===T-1" "switch_fire_mode"
sleep 1.5
send host "echo ===T-2" "switch_fire_mode"
sleep 1.5
send host "echo ===HUMAN-T-DONE"
sleep 1
send host "echo ===HUMANIZE" "tf_dev_zombie_make 4" "tf_dev_zombie_skill 4" "tf_dev_zombie_human 4" "tf_dev_zombie_make 4"
sleep 1.5
send host "tf_test_zombie skill arm 4"
sleep 2
send host "echo ===DEATH" "tf_dev_zombie_make 5" "tf_dev_zombie_skill 5" "tf_dev_kill 5" "tf_dev_zombie_skill 5" "echo ===DEATH-DONE"
sleep 3
send host "echo ===DONE"
sleep 2
send host "quit"
waitstop host 40
