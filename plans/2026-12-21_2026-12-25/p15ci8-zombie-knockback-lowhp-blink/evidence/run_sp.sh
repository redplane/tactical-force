#!/bin/bash
# P15ci.8 run sp: single-player de_dust2_cz: P15cd.3 knockback unchanged (tf_test_knockback), the self-tests, the Zombie rules are inert
source /d/big-projects/hl/.claude/worktrees/agent-af9a3bd3c12fbcbab/.tools/drv.sh
newrun ci8-sp; MAXP=1
trap 'collect' EXIT
boot host "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 10
mark host
send host "echo ===SP" "god" "tf_test_knockback 1 all" "tf_test_zombie match" "tf_zombie_selftest" "tf_weapons_selftest" "tf_damage_kind_selftest" "echo ===SP-DONE"
waitlog host "===SP-DONE" 120
sleep 2
send host "quit"
waitstop host 40
