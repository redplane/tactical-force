. /d/big-projects/hl/.tools/p12i/lib.sh
OUT=$DIST/p12i_e17.cfg
{ PRE; echo "echo E17_BEGIN"; echo "tf_trigger_selftest"; echo "tf_dev_trigger"; GIVE1 awp weapon_awp
  echo "+attack"; W 1; echo "-attack"; echo "+reload"; W 1; echo "-reload"; W 700
  echo "+attack2"; W 1; echo "-attack2"; W 60; echo "+attack"; W 1; echo "-attack"; W 300
  echo "echo E17_END"; W 20; echo "quit"; } > $OUT
