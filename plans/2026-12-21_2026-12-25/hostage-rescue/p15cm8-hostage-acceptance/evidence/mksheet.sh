#!/bin/sh
# usage: mksheet.sh <shots folder under .tools/shots> <cols> <tile width>   -> .tools/sheet-<folder>.jpg
here=$(cd "$(dirname "$0")" && pwd)
WT=$(cd "$here/../../../../.." && pwd)
d="$WT/.tools/shots/$1"
python -I "$here/sheet.py" sheet "$WT/.tools/sheet-$1.jpg" $2 $3 "$d"/*.png
