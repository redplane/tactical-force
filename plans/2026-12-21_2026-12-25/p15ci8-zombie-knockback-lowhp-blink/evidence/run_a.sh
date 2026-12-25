#!/bin/bash
# P15ci.8 run a: Zombie match with bots on de_dust2_cz: the self-tests and the tf_test_zombie stages knock / regen / blink, then the existing zombie stages
source /d/big-projects/hl/.claude/worktrees/agent-af9a3bd3c12fbcbab/.tools/drv.sh
newrun ci8-a; MAXP=12
trap 'collect' EXIT
LOGF=$ROOT/dist/x64/engine.log
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 9" "tf_dev_zombie_countdown 8" "tf_dev_zombie_pick 2" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "notarget" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 12
mark host
send host "echo ===ROUND" "tf_dev_round_restart"
waitlog host "TFZOMBIE select living" 60 || exit 1
sleep 2
send host "echo ===STAGES" "tf_dev_zombie_make 4" "tf_test_zombie damage" "tf_test_zombie knock 2" "tf_test_zombie regen 2" "tf_test_zombie blink 2" "echo ===STAGES-DONE"
waitlog host "===STAGES-DONE" 60
sleep 4
send host "tf_test_zombie knock check 2" "echo ===CHECK-DONE"
waitlog host "===CHECK-DONE" 30
send host "echo ===SELFTESTS" "tf_zombie_selftest" "tf_bot_selftest" "tf_navmesh_selftest" "tf_weather_selftest" "tf_damage_kind_selftest" "echo ===SELFTESTS-DONE"
waitlog host "===SELFTESTS-DONE" 120
# the existing healing test (P15ci.2) on a hidden, frozen zombie: the first heal 3 s or more after he is still and unhurt
send host "tf_test_botzombie zombie freezehumans" "tf_test_botzombie zombie hide 2" "tf_test_botzombie zombie freeze 2" "tf_test_zombie heal arm 2" "echo ===HEAL-ARMED"
sleep 6
send host "tf_test_zombie heal check 2" "tf_test_zombie speed" "tf_dev_zombie_make 1" "echo ===HEAL-DONE"
waitlog host "===HEAL-DONE" 30
send host "tf_test_zombie skill arm 1" "echo ===SK1"
sleep 3
send host "tf_test_zombie skill check 1" "echo ===SK2"
sleep 2
send host "quit"
waitstop host 40
