#!/bin/sh
# usage: kill_instance.sh <tag>...   stops the xash3d.exe instances of THIS worktree's .tools/instance/<tag> only (never another process; the engine.log is copied to extracts/partial-<tag>.txt first)
here=$(cd "$(dirname "$0")" && pwd)
WT=$(cd "$here/../../../../.." && pwd)
for tag in "$@"; do
  inst="$WT/.tools/instance/$tag"
  [ -f "$inst/engine.log" ] && cp "$inst/engine.log" "$here/extracts/partial-$tag.txt"
  for pid in $(wmic process where "name='xash3d.exe'" get ProcessId,ExecutablePath 2>/dev/null | tr -d '\r' | grep -i -F "$(cygpath -w "$inst")" | awk '{print $NF}'); do taskkill //PID $pid //F > /dev/null 2>&1; done
done
