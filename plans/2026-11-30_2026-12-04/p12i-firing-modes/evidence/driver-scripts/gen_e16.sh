. /d/big-projects/hl/.tools/p12i/lib.sh
for f in 30 100 300; do
OUT=$DIST/p12i_e16_$f.cfg
{ ALIASES; echo "developer 2"; echo "host_framerate 0"; echo "fps_max $f"; echo "sv_cheats 1"; W $((f*3))
  
  echo "sv_cheats 1"; echo "give awp"; W $((f/2)); echo "use weapon_awp"; W $((f*3))
  echo "echo E16_${f}_BEGIN"; echo "+attack"; W 1; echo "-attack"; echo "+reload"; W 1; echo "-reload"; W $((f*5)); echo "echo E16_${f}_END"; W 20; echo "quit"
} > $OUT
done
