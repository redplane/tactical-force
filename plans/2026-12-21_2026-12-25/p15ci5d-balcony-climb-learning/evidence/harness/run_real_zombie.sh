#!/bin/bash
# the real build: a Zombie match with 8 bots for 150 s on cs_italy_cz; the quiet engine.log must show no Host_Error / Sys_Error / crash
export TF_EXPECT_KIND=game
source "$(dirname "$0")/drv.sh"
NAME=$1; MAP=${2:-cs_italy_cz}
newrun $NAME; MAXP=12
rm -f $ROOT/dist/x64/tactical-force/maps/$MAP.tfclimb
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 5" "tf_bot_quota 8" "map $MAP"
launch_host
sleep 190
send host "quit"
sleep 6
cp $ROOT/dist/x64/engine.log $RUN/real-engine.log 2>/dev/null
ls -la $ROOT/dist/x64/tactical-force/maps/$MAP.tfclimb > $RUN/tfclimb.txt 2>&1
