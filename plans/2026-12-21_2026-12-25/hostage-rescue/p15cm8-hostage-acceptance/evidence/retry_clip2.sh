#!/bin/sh
# clip 2 again until the coward's run to cover is long (the shooter's place is random: moved=44 u is a step behind a pillar, a good clip is 150 u or more)
here=$(cd "$(dirname "$0")" && pwd)
for i in 1 2 3 4; do
  sh "$here/run_clips.sh" 2
  m=$(grep -a -o "moved=[0-9]*" "$here/extracts/log-clip2.txt" | head -1 | cut -d= -f2)
  echo "attempt $i moved=$m" >> "$here/extracts/clip2-attempts.txt"
  [ "${m:-0}" -ge 150 ] && break
done
