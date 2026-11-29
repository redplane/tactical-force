#!/bin/bash
# usage: shots.sh <name> [pw]  : move the new screenshots (dist/x64/tactical-force/scrshots) to .tools/p12i/full/<name>/ and make ev/<name>.jpg (montage, panels in time order)
N=$1; PW=${2:-384}
D=/d/big-projects/hl/.tools/p12i/full/$N
rm -rf "$D"; mkdir -p "$D"
SRC=/d/big-projects/hl/dist/x64/tactical-force/scrshots
i=1; for f in $(ls "$SRC"/*.png 2>/dev/null | sort); do mv "$f" "$D/$(printf '%02d' $i).png"; i=$((i+1)); done
echo "$((i-1)) screenshots"
[ $((i-1)) -gt 0 ] && powershell -NoProfile -File "D:/big-projects/hl/.tools/p12g/montage5.ps1" -Dir "D:/big-projects/hl/.tools/p12i/full/$N" -Out "D:/big-projects/hl/.tools/p12i/ev/$N.jpg" -PW $PW
