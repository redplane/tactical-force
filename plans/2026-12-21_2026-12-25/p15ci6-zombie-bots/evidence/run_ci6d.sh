#!/bin/bash
# P15ci.6 run d: a natural Zombie match, 9 bots on de_dust2_cz, two first zombies (4 first zombies would need 16 players), nothing frozen, nothing forced: the phases, the stalks, the swarm cycles, the flees, the sprints over about 100 s
source /d/big-projects/hl-p15ci7/.tools/drv.sh
newrun ci6-d; MAXP=12
trap 'collect' EXIT
LOGF=$ROOT/dist/x64/engine.log
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 9" "tf_dev_zombie_countdown 10" "tf_dev_zombie_pick 2" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "notarget" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal"
sleep 12
mark host
send host "echo ===ROUND" "tf_dev_round_restart"
waitlog host "TFZOMBIE select living" 60 || exit 1
for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18; do
  sleep 5
  send host "echo ===POLL-$i" "tf_test_botzombie zombie status" "tf_test_botzombie zombie phase"
done
send host "quit"
waitstop host 40
