#!/bin/sh
# usage: run_client.sh <instance name> <port> [engine args...]; a second game instance of THIS worktree (scripts\run.bat TF_INSTANCE: its own engine.log in .tools\instance\<name>), test build, scratch loadout dir, no mouse capture, no focus steal
WT=$(cd "$(dirname "$0")/../../../../.." && pwd)
name=$1; port=$2; shift 2
mkdir -p "$WT/.tools/loadout-$name"
cd "$WT" && TF_EXPECT_KIND=test TF_INSTANCE="$name" TF_INSTANCE_PORT="$port" TF_WINDOW_SIZE=1280x720 TF_LOADOUT_DIR="$(cygpath -w "$WT/.tools/loadout-$name")" TF_NO_MOUSE=1 scripts/run.bat x64 "$@"
