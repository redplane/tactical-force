#!/bin/bash
# P15ci.5c: a hunt from start to end on de_dust2_cz (quick: tf_dev_bot_zombie_quiet 5 only to shorten the wait; the real 45 s is shown by run_quiet.sh).
# bot 3 aggressive, the one zombie (bot 2) hidden and frozen; the hunter walks to it, fights it, the hunt ends, it walks back to its place as a holder.
source "$(dirname "$0")/../../../../.tools/drv.sh"
NAME=${1:-hunt-dust2}
newrun $NAME; MAXP=12
trap 'collect' EXIT
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 60" "tf_dev_zombie_countdown 20" "tf_dev_zombie_pick 2" "tf_dev_bot_zombie_quiet 5" "map de_dust2_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 10
mark host
send host "echo ===ROUND" "tf_dev_round_restart"
waitlog host "TFBOTZ groups serial=[0-9]* bots=[1-9]" 60 || exit 1
send host "tf_test_botzombie human trait 3 aggressive" "tf_test_botzombie human trait 4 neutral" "tf_test_botzombie human trait 5 defensive"
mark host
waitlog host "TFBOTZ countdown-end" 60 || exit 1
send host "echo ===END" "tf_test_botzombie zombie hide 2" "tf_test_botzombie zombie freeze 2" "tf_test_botzombie human status"
for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
  sleep 10; send host "echo ===P$i" "tf_test_botzombie human status"
  # after 60 s the hunter has reached and fought the zombie: it is hidden again, 10 s with no zombie seen end the hunt, the hunter walks back to its place
  [ $i = 6 ] && send host "echo ===HIDE-AGAIN" "tf_test_botzombie zombie hide 2" "tf_test_botzombie zombie freeze 2"
done
send host "quit"
waitstop host 40
