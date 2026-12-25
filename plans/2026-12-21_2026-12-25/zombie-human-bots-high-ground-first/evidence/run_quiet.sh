#!/bin/bash
# P15ci.5c: the quiet-time hunt with the REAL 45 s (no tf_dev_bot_zombie_quiet). cs_italy_cz, 3 human bots on the west balcony (bot 3 aggressive, bot 4 neutral, bot 5 defensive),
# the one zombie (bot 2) hidden out of sight and frozen. usage: run_quiet.sh <name> <control 0|1>
#   control 1: at 30 s after the countdown's end a frozen zombie is put 12 m in front of bot 3 for 3 s (it sees it: the group's clock restarts), then hidden again: no hunt at 45 s, the hunt about 45 s later.
# Then (both): the hunter's end of hunt: a 1 % zombie 15 m in front of it, killed: hunt-end -> holder, back on the balcony.
source "$(dirname "$0")/../../../../.tools/drv.sh"
NAME=${1:-quiet}; CONTROL=${2:-0}
newrun $NAME; MAXP=12
trap 'collect' EXIT
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 60" "tf_dev_zombie_countdown 30" "tf_dev_zombie_pick 2" "map cs_italy_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 8
send host "god" "tf_bot_add ct normal" "tf_bot_add t normal" "tf_bot_add ct normal" "tf_bot_add t normal"
sleep 10
mark host
send host "echo ===ROUND" "tf_dev_round_restart"
waitlog host "TFBOTZ groups serial=[0-9]* bots=[1-9]" 60 || exit 1
sleep 2
send host "tf_test_botzombie human trait 3 aggressive" "tf_test_botzombie human trait 4 neutral" "tf_test_botzombie human trait 5 defensive" \
  "tf_dev_bot_place 3 -1084 796 196 225" "tf_dev_bot_place 4 -1084 712 196 225" "tf_dev_bot_place 5 -900 712 196 225" \
  "tf_test_botzombie human goto 3 486" "tf_test_botzombie human goto 4 487" "tf_test_botzombie human goto 5 488"
mark host
waitlog host "TFBOTZ countdown-end" 60 || exit 1
send host "echo ===END" "tf_test_botzombie zombie hide 2" "tf_test_botzombie zombie freeze 2" "tf_test_botzombie human roles" "tf_test_botzombie human status"
T0=$(date +%s)
sleep 20
send host "echo ===T20" "tf_test_botzombie human quiet 0" "tf_test_botzombie human quiet 1" "tf_test_botzombie human quiet 2" "tf_test_botzombie human hunter 3 0"
if [ "$CONTROL" = 1 ]; then
  sleep 10
  send host "echo ===SHOWN" "tf_test_botzombie zombie unfreeze 2" "tf_test_botzombie human place 3 2 12"
  sleep 3
  send host "tf_test_botzombie zombie hide 2" "tf_test_botzombie zombie freeze 2"
  sleep 14
  send host "echo ===T47" "tf_test_botzombie human hunter 3 0"
  waitlog host "TFBOTZ hunt-start bot=3" 80 || true
else
  sleep 22
  send host "echo ===T42" "tf_test_botzombie human hunter 3 0"
  waitlog host "TFBOTZ hunt-start bot=3" 30 || true
fi
sleep 3
send host "echo ===HUNTING" "tf_test_botzombie human hunter 3 1" "tf_test_botzombie human status"
sleep 20
send host "echo ===T90" "tf_test_botzombie human hunter 4 0" "tf_test_botzombie human hunter 5 0" "tf_test_botzombie human status"
# the end of the hunt: the hunter fights a zombie put in front of it for 4 s, then the zombie is hidden again: 10 s with no zombie seen after a fight ends the hunt (hunt-end ... -> holder), and it walks back to its place on the balcony
send host "echo ===FIGHT" "tf_test_botzombie zombie unfreeze 2" "tf_test_botzombie human place 3 2 15"
sleep 4
send host "tf_test_botzombie zombie hide 2" "tf_test_botzombie zombie freeze 2"
waitlog host "TFBOTZ hunt-end bot=3" 40 || true
sleep 30
send host "echo ===BACK" "tf_test_botzombie human hunter 3 0" "tf_test_botzombie human status"
sleep 3
send host "quit"
waitstop host 40
