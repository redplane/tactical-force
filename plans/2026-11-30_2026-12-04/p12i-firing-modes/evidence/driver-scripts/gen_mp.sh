#!/bin/bash
# usage: gen_mp.sh <name> <body: e14|e15>  ; writes the host cfg p12i_<name>A.cfg (dist) and the client B cfg p12i_<name>B.cfg (client2)
. /d/big-projects/hl/.tools/p12i/lib.sh
N=$1; BODY=$2
A=$DIST/p12i_${N}A.cfg
B=/d/big-projects/hl/.tools/p11o/client2/tactical-force/p12i_${N}B.cfg
declare -A CODE=( [usp]=hk-usp [colt]=colt-python [awp]=awp [m3]=m3 )
declare -A CLS=( [usp]=weapon_hkusp [colt]=weapon_coltpython [awp]=weapon_awp [m3]=weapon_m3 )
declare -A OTHER=( [usp]=awp [colt]=awp [awp]=hk-usp [m3]=hk-usp )
declare -A OTHERCLS=( [usp]=weapon_awp [colt]=weapon_awp [awp]=weapon_hkusp [m3]=weapon_hkusp )
CLICK() { echo "+attack"; W 1; echo "-attack"; }
{ ALIASES; echo "developer 2"; echo "fps_max 100"; for i in 1 2 3 4 5 6; do W 300; echo "sv_cheats 1"; done; W 30000; echo "quit"; } > $A
E3() { w=$1; echo "echo E3_${w}_BEGIN"; GIVE1 ${CODE[$w]} ${CLS[$w]}; CLICK; echo "+reload"; W 1; echo "-reload"; W 450; echo "echo E3_${w}_END"; }
E5() { w=$1; echo "echo E5_${w}_BEGIN"; echo "sv_cheats 1"; echo "give ${OTHER[$w]}"; W 30; GIVE1 ${CODE[$w]} ${CLS[$w]}
  CLICK; echo "+reload"; W 1; echo "-reload"; W 8; echo "use ${OTHERCLS[$w]}"; W 5; echo "use ${CLS[$w]}"; W 400; echo "echo E5_${w}_END"; }
{
ALIASES; echo "developer 2"; echo "fps_max 100"; echo "connect 127.0.0.1"
W 500; echo "cl_lw ${CLLW:-1}"; echo "cl_showerror 1"; W 50
echo "echo MPB_JOINED"
case $BODY in
e14)
  for w in usp colt awp m3; do E3 $w; done
  for w in usp colt awp m3; do E5 $w; done
  echo "echo E8A_BEGIN"; GIVE1 m3 weapon_m3; echo "+attack"; W 300; echo "-attack"; W 300; echo "echo E8A_END"
  echo "echo E8C_BEGIN"; echo "+attack"; W 1; echo "+reload"; W 1; echo "-reload"; W 120; echo "-attack"; W 500; echo "echo E8C_END"
  ;;
e13)
  echo "echo E13_BEGIN"; GIVE1 awp weapon_awp; CLICK; echo "+reload"; W 1; echo "-reload"; W 20; echo "kill"; W 350; echo "echo E13_DEAD"; echo "+attack"; W 5; echo "-attack"; W 300; echo "echo E13_RESPAWNED"; echo "sv_cheats 1"; echo "tf_dev_trigger"; W 5
  echo "+attack"; W 150; echo "-attack"; W 100; echo "echo E13_HELD_FIRE_DONE"; echo "tf_dev_trigger"; W 5; echo "echo E13_END"
  ;;
e15)
  E3S() { w=$1; L=$2; echo "echo E3_${w}_BEGIN"; GIVE1 ${CODE[$w]} ${CLS[$w]}; CLICK; echo "+reload"; W 1; echo "-reload"; CUR=2; SHOTAT $((L/10-5)); SHOTAT $((L/10+15)); W 450; echo "echo E3_${w}_END"; }
  E3S awp 1914; E3S m3 1056; E5 usp
  ;;
esac
echo "echo MPB_END"; W 30; echo "quit"
} > $B
echo "generated $A $B"
