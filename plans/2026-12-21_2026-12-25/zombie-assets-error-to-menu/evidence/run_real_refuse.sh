#!/bin/bash
# Real build, zombie player model hidden: the host is sent back to the menu, the quiet engine.log holds the error, the process stays alive.
# usage: run_real_refuse.sh <name> <none|model>
export TF_EXPECT_KIND=game
source /d/big-projects/hl-botstuck/.tools/drv.sh
NAME=${1:-real}; HIDE=${2:-model}
T=$ROOT/dist/x64/tactical-force
MODEL=$T/models/player/zombie/zombie.mdl
restore() { [ -f $MODEL.hidden ] && mv $MODEL.hidden $MODEL; }
trap 'restore; collect' EXIT
[ "$HIDE" = model ] && mv $MODEL $MODEL.hidden
newrun $NAME; MAXP=12
boot host "tf_mode zombie" "setinfo _tfteam 1" "mp_roundtime 5" "map de_dust2_cz"
sed -i '/^developer 2/d' $TFDIR/boot_host.cfg
launch_host
sleep 75
send host "screenshot"
sleep 4
tasklist //FI "IMAGENAME eq xash3d.exe" 2>/dev/null | grep -c xash3d | sed 's/^/process-count: /'
if [ "$HIDE" = none ]; then sleep 40; fi
send host "quit"
waitstop host 40
cp $ROOT/dist/x64/engine.log $RUN/engine-real-$NAME.log
