#!/bin/sh
# usage: run_clips.sh <n> [<n> ...]   records clip<n>.cfg (1280x720, per-frame screenshots at sys_timescale 0.15) and makes .tools/clips/<name>.mp4 with scripts/make-clip.py
# names: 1 call-follow-rescue, 2 coward-flees-to-cover, 3 scared-pose-and-voice, 4 round-end-with-hud, 5 rebel-weapon-limit
here=$(cd "$(dirname "$0")" && pwd)
WT=$(cd "$here/../../../../.." && pwd)
for n in "$@"; do
  case $n in
    1) name=01-call-follow-rescue; map=cs_office;;
    2) name=02-coward-flees-to-cover; map=cs_office;;
    3) name=03-scared-pose-and-voice; map=cs_office;;
    4) name=04-round-end-with-hud; map=cs_office;;
    5) name=05-rebel-weapon-limit; map=cs_office;;
  esac
  rm -f "$WT"/dist/x64/tactical-force/scrshots/${map}_shot*.png
  TF_WINDOW_SIZE=1280x720 sh "$here/run_cfg.sh" $map clip$n 27140 clip$n.cfg 2400 "$here/extracts/log-clip$n.txt"
  mkdir -p "$WT/.tools/clipshots/c$n"
  rm -f "$WT"/.tools/clipshots/c$n/*.png
  mv "$WT"/dist/x64/tactical-force/scrshots/${map}_shot*.png "$WT/.tools/clipshots/c$n/"
  python -I "$WT/scripts/make-clip.py" --shots "$WT/.tools/clipshots/c$n" --timescale 0.15 --out "$WT/.tools/clips/$name.mp4"
done
echo clips-done > "$here/extracts/clips.done"
