. /d/big-projects/hl/.tools/p12i/gen_lib.sh
OUT=/d/big-projects/hl/dist/x64/tactical-force/p12i_e1.cfg
{ ALIASES; echo "developer 2"; echo "fps_max 100"
W 300
echo "echo E1_BEGIN"
for t in tf_trigger_selftest tf_weapons_selftest tf_accuracy_selftest tf_scope_selftest tf_crosshair_selftest tf_hud_selftest tf_minimap_selftest; do echo "echo SUITE_$t"; echo $t; W 5; done
echo "echo E1_END"; W 20; echo "quit"
} > $OUT
