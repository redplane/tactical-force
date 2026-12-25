#!/bin/bash
# P15ci.8 run mp: multiplayer classic game play (no Zombie match): P15cd.3 knockback unchanged for humans and bots, the zombie rules inert
source /d/big-projects/hl/.claude/worktrees/agent-af9a3bd3c12fbcbab/.tools/drv.sh
newrun ci8-mp; MAXP=8
trap 'collect' EXIT
boot host "tf_mode classic" "setinfo _tfteam 1" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 40
mark host
send host "echo ===MP" "tf_test_knockback 1 all" "tf_test_knockback 1 all bot" "tf_test_zombie match" "tf_zombie_selftest" "tf_ghost_selftest" "echo ===MP-DONE"
waitlog host "===MP-DONE" 120
sleep 2
send host "quit"
waitstop host 40
