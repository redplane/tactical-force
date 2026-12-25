#!/bin/bash
# P15ci.8 real-build smoke: the REAL game (BUILD_KIND game, quiet), a Zombie match with 6 bots on de_dust2_cz, 60 s, quit; the engine.log must hold no Host_Error / Sys_Error / crash line
export TF_EXPECT_KIND=game
source /d/big-projects/hl/.claude/worktrees/agent-af9a3bd3c12fbcbab/.tools/drv.sh
export TF_EXPECT_KIND=game
newrun ci8-real; MAXP=12
trap 'collect' EXIT
boot host "tf_mode zombie" "mp_roundtime 9" "tf_dev_zombie_countdown 8" "map de_dust2_cz"
launch_host
sleep 40
send host "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 60
send host "quit"
sleep 10
