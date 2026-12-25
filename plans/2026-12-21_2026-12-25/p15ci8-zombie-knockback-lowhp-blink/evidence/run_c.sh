#!/bin/bash
# P15ci.8 run c: a natural Zombie match with 7 bots on de_dust2_cz (human bots shoot the zombie bots: real shoves, heal blocks, low-health lines), then the speed trace of a running
# zombie bot shot once (no skill, then with the skill), the host stays a (god, notarget) human far away
source /d/big-projects/hl/.claude/worktrees/agent-af9a3bd3c12fbcbab/.tools/drv.sh
newrun ci8-c; MAXP=12
trap 'collect' EXIT
LOGF=$ROOT/dist/x64/engine.log
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 9" "tf_dev_zombie_countdown 8" "tf_dev_zombie_pick 2" "tf_weather off" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 12
mark host
send host "echo ===ROUND" "tf_dev_round_restart"
waitlog host "TFZOMBIE select living" 60 || exit 1
sleep 20
send host "echo ===TRACE1" "tf_test_zombie knocktrace 2 1"
sleep 3
send host "echo ===TRACE2" "tf_dev_zombie_skill 2"
sleep 1.5
send host "tf_test_zombie knocktrace 2 1"
sleep 3
send host "echo ===END"
sleep 20
send host "quit"
waitstop host 40
