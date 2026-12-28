#!/bin/sh
# usage: run_sessions.sh <map> <label> [extra engine args]   runs st_sessA / B / C one after the other (one match each: a match ends after tf_rounds_target rounds),
# the screenshots of each run are moved to .tools/shots/<label>-<A|B|C>/ ; logs to extracts/log-session-<label>-<A|B|C>.txt
here=$(cd "$(dirname "$0")" && pwd)
WT=$(cd "$here/../../../../.." && pwd)
map=$1; label=$2; shift 2
for part in ${PARTS:-A B C}; do
  sh "$here/run_cfg.sh" $map "$label-$part" ${PORT:-27050} st_sess$part.cfg 1500 "$here/extracts/log-session-$label-$part.txt" "$@"
  mkdir -p "$WT/.tools/shots/$label-$part"
  mv "$WT"/dist/x64/tactical-force/scrshots/${map}_shot*.png "$WT/.tools/shots/$label-$part/" 2>/dev/null
done
echo sessions-done > "$here/extracts/sessions-$label.done"
