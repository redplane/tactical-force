#!/bin/bash
# exploratory: where is zombie bot 2
source /d/big-projects/hl/.claude/worktrees/agent-af9a3bd3c12fbcbab/.tools/drv.sh
newrun ci8-b0; MAXP=12
trap 'collect' EXIT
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
send host "tf_test_botzombie zombie freezehumans" "tf_test_botzombie zombie freeze 2" "tf_test_botzombie zombie hurt 2 19" "tf_test_botzombie zombie status" "echo ===X"
sleep 3
send host "quit"
waitstop host 40
