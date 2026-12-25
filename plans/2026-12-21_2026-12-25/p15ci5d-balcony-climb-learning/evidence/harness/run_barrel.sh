#!/bin/bash
# Barrel-hop measurement (P15ci.5d design): per trial a fresh map load (the map-wide closed links are per map load), NB human bots placed at the foot of the
# cs_italy_cz west balcony (start points given), each sent to a deck node; positions sampled every frame (fps 60) for 12 s; tf_bot_debug 1 logs the link
# styles and stuck nudges. The bots stay connected across the map loads (added once).
# usage: run_barrel.sh <name> <trials> <nbots> <start1> [start2 ...]   start = x,y,z,yaw (bot k uses start k, or the last one)
source "$(dirname "$0")/drv.sh"
NAME=$1; RN=$2; NB=$3; shift 3; STARTS=("$@")
newrun $NAME; MAXP=12
trap 'collect' EXIT
IFS=";" read -ra XC <<< "${CFGX:-}"
boot host "${XC[@]}" "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 60" "tf_dev_zombie_countdown 600" "tf_bot_debug 1" "map cs_italy_cz"
launch_host
waitlog host "level loaded" 240 || exit 1
sleep 6
ADD=()
for k in $(seq 1 $NB); do ADD+=("tf_bot_add ct normal"); done
send host "god" "${ADD[@]}"
sleep 8
SAMP=()
for i in $(seq 1 ${SEQN:-450}); do SAMP+=("tf_test_botzombie human status" "wait" "wait" "wait" "wait" "wait" "wait"); done
NODES=(486 489 487 488)
for r in $(seq 1 $RN); do
  mark host
  send host "echo ===TRIAL r=$r nb=$NB" "map cs_italy_cz"
  waitlog host "level loaded" 120 || exit 1
  sleep 6
  mark host
  send host "god" "tf_dev_round_restart"
  waitlog host "TFBOTZ groups serial=[0-9]* bots=[1-9]" 60 || exit 1
  sleep 2
  CMDS=()
  for k in $(seq 1 $NB); do
    st=${STARTS[$((k-1))]:-${STARTS[-1]}}
    IFS=, read X Y Z YAW <<< "$st"
    b=$((k+1))
    CMDS+=("tf_dev_bot_place $b $X $Y $Z $YAW" "tf_test_botzombie human goto $b ${NODES[$((k-1))]}")
  done
  send host "${CMDS[@]}" "echo ===SAMPLE-BEGIN" "${SAMP[@]}" "echo ===SAMPLE-END"
  sleep ${SLP:-60}
  send host "echo ===RESULT r=$r" "tf_test_botzombie human status"
  sleep 2
done
if [ -n "${POST:-}" ]; then IFS=";" read -ra PC <<< "$POST"; send host "${PC[@]}"; sleep 4; fi
send host "quit"
waitstop host 40
