#!/bin/bash
# P15ci.6 run c: scenes on de_dust2_cz with 9 bots (the humans stand still: they see, aim and fire, they never walk): a hurt zombie flees (a sprint when it can pay) and heals and resumes; a zombie boxed in by humans
# makes its last stand; a live frag next to a zombie (it steps out); the sprint counts
source /d/big-projects/hl-p15ci7/.tools/drv.sh
newrun ci6-c; MAXP=12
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
PICKED=$(grep -a "TFZOMBIE select living" $LOGF | tail -n 1 | sed -n 's/.*picked=\(.*\)$/\1/p' | tr ',' ' ')
FREE=""; for i in 3 4 5 6 7 8 9 10; do case " $PICKED " in *" $i "*) ;; *) FREE="$FREE $i";; esac; done
set -- $FREE; A=$1; B=$2; C=$3; D=$4
echo "picked=$PICKED free=$FREE flee/heal bot=$A sprint-flee bot=$B laststand bot=$C frag bot=$D" >> $RUN/notes.txt
sleep 1
# the scene zombies are made now, hidden out of every human's sight, and stand still until their scene; the humans stand still too
for z in $PICKED; do send host "tf_test_botzombie zombie freeze $z"; done
send host "tf_dev_zombie_make $A 1000" "tf_dev_zombie_make $B 2500" "tf_dev_zombie_make $D 2500"
sleep 1
send host "tf_test_botzombie zombie hide $A" "tf_test_botzombie zombie freeze $A" "tf_test_botzombie zombie freezehumans" "tf_test_botzombie zombie force 0"
sleep 1
send host "tf_test_botzombie zombie hide $B" "tf_test_botzombie zombie freeze $B" "tf_test_botzombie zombie hide $D" "tf_test_botzombie zombie freeze $D"
sleep 1
# 2. flee and heal: a zombie of 1000 HP hurt to 25 % (it cannot pay the 500 HP sprint)
send host "echo ===FLEE" "tf_test_botzombie zombie unfreeze $A"
sleep 1
send host "tf_test_botzombie zombie hurt $A 25"
for i in 1 2 3 4 5 6 7 8 9 10; do
  sleep 3
  send host "echo ===FLEE-POLL-$i" "tf_test_botzombie zombie status"
  if grep -a -q "TFBOTZ resume bot=$A" $LOGF; then break; fi
done
send host "tf_test_botzombie zombie healed $A 250" "tf_test_botzombie zombie state $A stalk|rush|roam"
sleep 2
# 3. a flee that sprints: 2500 HP hurt to 25 % = 625 HP, the 500 HP cost leaves 125
send host "echo ===FLEE-SPRINT" "tf_test_botzombie zombie unfreeze $B"
sleep 1
send host "tf_test_botzombie zombie hurt $B 25"
sleep 4
send host "tf_test_botzombie zombie status"
sleep 3
send host "tf_test_botzombie zombie skill 0"
sleep 1
# 4. a live frag 4 m from a zombie
send host "echo ===FRAG" "tf_test_botzombie zombie unfreeze $D"
sleep 1
send host "tf_test_botzombie zombie frag $D 0 4"
sleep 2
send host "tf_test_botzombie zombie fragcheck $D" "tf_test_botzombie zombie status"
sleep 3
# 4. last stand: every living human still standing is boxed round a zombie at 2.5 m, then it is hurt
send host "echo ===LASTSTAND" "tf_dev_zombie_make $C 2500" "tf_test_botzombie zombie surround $C"
sleep 1
send host "tf_test_botzombie zombie hurt $C 20"
sleep 2
send host "tf_test_botzombie zombie state $C laststand" "tf_test_botzombie zombie status"
sleep 4
send host "tf_test_botzombie zombie status"
send host "echo ===SKILL" "tf_test_botzombie zombie status"
sleep 2
send host "quit"
waitstop host 40
