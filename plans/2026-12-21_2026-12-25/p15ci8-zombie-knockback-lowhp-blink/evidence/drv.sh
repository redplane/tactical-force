#!/bin/bash
# driver library (source it). Instances: host (dist\x64) and j1, j2 ... (.tools/instance/<n>)
ROOT=/d/big-projects/hl/.claude/worktrees/agent-a02c23a938aa76f8d
TFDIR=$ROOT/dist/x64/tactical-force
export TF_LOADOUT_DIR=D:/big-projects/hl/.claude/worktrees/agent-a02c23a938aa76f8d/.tools/loadout TF_NO_MOUSE=1 TF_EXPECT_KIND=${TF_EXPECT_KIND:-test}
declare -A STEP MARK
logof() { if [ "$1" = host ]; then echo $ROOT/dist/x64/engine.log; else echo $ROOT/.tools/instance/$1/engine.log; fi; }
# boot <inst> <extra cfg lines...>: writes boot_<inst>.cfg (poll loop) 
boot() {
  local inst=$1; shift
  STEP[$inst]=1
  {
    echo "developer 2"; echo "fps_max 60"
    echo 'alias w10 "wait;wait;wait;wait;wait;wait;wait;wait;wait;wait"'
    echo "sv_cheats 1"
    for l in "$@"; do echo "$l"; done
    echo "alias poll \"exec ${inst}_1.cfg;w10;poll\""
    echo "poll"
  } > $TFDIR/boot_$inst.cfg
}
# send <inst> <cmd>...: the next step file (each line one console command)
send() {
  local inst=$1; shift
  local n=${STEP[$inst]}
  { for l in "$@"; do echo "$l"; done; echo "echo ===STEP-$inst-$n"; echo "alias poll \"exec ${inst}_$((n+1)).cfg;w10;poll\""; } > $TFDIR/${inst}_$n.cfg
  STEP[$inst]=$((n+1))
  echo "[$(date +%T)] send $inst step $n: $*"
}
mark() { MARK[$1]=$(wc -l < $(logof $1)); }
# waitlog <inst> <pattern> <timeout s>: pattern in lines after mark (or whole log if no mark)
waitlog() {
  local f=$(logof $1) off=${MARK[$1]:-0} i
  for i in $(seq 1 $(( $3 * 2 ))); do
    if [ -f $f ] && tail -n +$((off+1)) $f 2>/dev/null | grep -q -- "$2"; then echo "[$(date +%T)] $1 saw: $2"; return 0; fi
    sleep 0.5
  done
  echo "[$(date +%T)] TIMEOUT $1: $2"; return 1
}
launch_host() { rm -f $ROOT/dist/x64/engine.log; ( cd $ROOT && cmd //c "scripts\run.bat x64 +maxplayers ${MAXP:-12} +exec boot_host.cfg -port 27115 $*" > $RUN/host.out 2>&1 & ) ; }
launch_j() { local inst=$1 port=$2; shift 2; rm -f $ROOT/.tools/instance/$inst/engine.log; ( cd $ROOT && TF_INSTANCE=$inst TF_INSTANCE_PORT=$port TF_WINDOW_SIZE=1600x900 cmd //c "scripts\run.bat x64 +exec boot_$inst.cfg $*" > $RUN/$inst.out 2>&1 & ) ; }
newrun() { RUN=$ROOT/.tools/runs/$1; rm -rf $RUN; mkdir -p $RUN; ls $TFDIR/scrshots > $RUN/shots_before.txt 2>/dev/null; rm -f $TFDIR/*_[0-9].cfg $TFDIR/*_[0-9][0-9].cfg; }
collect() { local inst; cp $ROOT/dist/x64/engine.log $RUN/host.log; for inst in "$@"; do cp $ROOT/.tools/instance/$inst/engine.log $RUN/$inst.log 2>/dev/null; done; ls $TFDIR/scrshots > $RUN/shots_after.txt 2>/dev/null; echo "[$(date +%T)] collected $RUN"; }
# wait until the process of an instance has ended (engine.log has the Stopped line) up to N s
waitstop() { local f=$(logof $1) i; for i in $(seq 1 $(( $2 * 2 ))); do grep -q "^Stopped with reason\|Crash:" $f 2>/dev/null && return 0; sleep 0.5; done; echo "TIMEOUT stop $1"; return 1; }
