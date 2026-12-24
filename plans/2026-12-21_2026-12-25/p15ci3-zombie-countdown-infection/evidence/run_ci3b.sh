#!/bin/bash
# P15ci.3 run b: selection with 6 and 10 players, damage rule, flash / frag on a zombie, infection (armoured, plain, stab), the last human infected, time-up win, last zombie dead win
source /d/big-projects/hl-p15cg6/.tools/drv.sh
newrun ci3-b; MAXP=12
trap 'collect' EXIT
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 9" "tf_dev_zombie_countdown 5" "tf_dev_zombie_pick 1" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal"
sleep 8
mark host
send host "echo ===R1" "tf_dev_round_restart"
waitlog host "TFZOMBIE select living=6" 60 || exit 1
sleep 1
send host "tf_dev_bot_pause 1" "echo ===SEL6" "tf_test_zombie round" "tf_dev_zombie_make 3" "echo ===DAMAGE" "tf_test_zombie damage" "echo ===FLASH" "tf_test_zombie flash" "echo ===FRAG" "tf_test_zombie frag" "echo ===TESTS1-DONE"
waitlog host "===TESTS1-DONE" 60 || exit 1
sleep 2
send host "echo ===INF-ARMOURED" "tf_test_zombie infect armoured 1" "screenshot" "echo ===INF-PLAIN" "tf_test_zombie infect plain 1" "echo ===INF-STAB" "tf_test_zombie infect stab 1" "echo ===INF-DONE" "tf_test_zombie round"
waitlog host "===INF-DONE" 60 || exit 1
sleep 2
mark host
send host "echo ===INF-LAST" "tf_test_zombie infect plain 1" "screenshot" "echo ===INF-LAST-DONE"
waitlog host "TFZOMBIE round-end" 20 || exit 1
sleep 2
send host "screenshot"
sleep 3
send host "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal"
mark host
waitlog host "TFZOMBIE select living=10" 60 || exit 1
sleep 1
send host "echo ===SEL10" "tf_test_zombie round" "screenshot" "echo ===SEL10-DONE"
waitlog host "===SEL10-DONE" 30 || exit 1
sleep 1
mark host
send host "tf_dev_round_time 3" "echo ===TIMEUP"
waitlog host "TFZOMBIE round-end" 30 || exit 1
sleep 1
send host "tf_dev_bot_pause 1" "screenshot"
sleep 2
mark host
waitlog host "TFZOMBIE select" 60 || exit 1
sleep 1
PICKED=$(grep -o "select living=10 count=2 picked=[0-9,]*" $ROOT/dist/x64/engine.log | tail -1 | sed 's/.*picked=//' | tr ',' ' ')
echo "picked: $PICKED"
mark host
KILLS=()
for p in $PICKED; do KILLS+=("tf_dev_kill $p"); done
send host "echo ===KILL-ZOMBIES" "${KILLS[@]}"
waitlog host "TFZOMBIE round-end" 30 || true
sleep 2
send host "screenshot" "echo ===DONE"
sleep 3
send host "quit"
waitstop host 40
collect
