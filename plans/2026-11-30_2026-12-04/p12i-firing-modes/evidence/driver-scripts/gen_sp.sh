#!/bin/bash
# usage: gen_sp.sh   : writes every single-player cfg of P12i (E2 to E13, E16) into dist/x64/tactical-force/p12i_*.cfg
. /d/big-projects/hl/.tools/p12i/lib.sh

# the 4 weapons: code class L(ms)
declare -A CODE=( [usp]=hk-usp [colt]=colt-python [awp]=awp [m3]=m3 )
declare -A CLS=( [usp]=weapon_hkusp [colt]=weapon_coltpython [awp]=weapon_awp [m3]=weapon_m3 )
declare -A LMS=( [usp]=367 [colt]=743 [awp]=1914 [m3]=1056 )
declare -A OTHER=( [usp]=awp [colt]=awp [awp]=hk-usp [m3]=hk-usp )
declare -A OTHERCLS=( [usp]=weapon_awp [colt]=weapon_awp [awp]=weapon_hkusp [m3]=weapon_hkusp )
LOGS="tf_spread_log 1"

END() { echo "echo $1_END"; W 30; echo "quit"; }
CLICK() { echo "+attack"; W 1; echo "-attack"; }

for w in usp colt awp m3; do
  c=${CODE[$w]}; k=${CLS[$w]}; L=${LMS[$w]}
  # E3: R one frame after the shot; screenshots at +0.10 s, L-0.05 s, L+0.15 s
  { PRE; GIVE1 $c $k; echo "echo E3_${w}_BEGIN"; CLICK; echo "+reload"; W 1; echo "-reload"; CUR=2
    SHOTAT 10; SHOTAT $((L/10-5)); SHOTAT $((L/10+15)); W 400; END E3_$w; } > $DIST/p12i_e3_$w.cfg
  # E4: three taps during the animation
  { PRE; GIVE1 $c $k; echo "echo E4_${w}_BEGIN"; echo "+attack"; W 1; echo "-attack"
    for i in 1 2 3; do echo "+reload"; W 1; echo "-reload"; W 1; done; W 500; END E4_$w; } > $DIST/p12i_e4_$w.cfg
  # E5: shot, R, switch away and back before L, then 3 s
  { PRE; echo "sv_cheats 1"; echo "give ${OTHER[$w]}"; W 30; GIVE1 $c $k; echo "echo E5_${w}_BEGIN"
    CLICK; echo "+reload"; W 1; echo "-reload"; W 1; echo "use ${OTHERCLS[$w]}"; W 3; echo "use $k"; W 400
    echo "echo E5_${w}_SWITCHED_BACK_3S"; END E5_$w; } > $DIST/p12i_e5_$w.cfg
done

# E6 AWP scoped (a) zoom, fire, R at once, shots at 1.50 s and 2.0 s; (b) zoom, fire, no R, shots at 0.05, 1.50 s; (c) zoom, fire, R, fire again at 1.46 s
{ PRE; GIVE1 awp weapon_awp; echo $LOGS; echo "tf_spread_debug 1"; echo "+attack2"; W 1; echo "-attack2"; W 60; echo "echo E6A_BEGIN"; echo "screenshot"; W 3
  CLICK; echo "+reload"; W 1; echo "-reload"; CUR=2; SHOTAT 150; SHOTAT 200; W 400; END E6A; } > $DIST/p12i_e6a.cfg
{ PRE; GIVE1 awp weapon_awp; echo $LOGS; echo "tf_spread_debug 1"; echo "+attack2"; W 1; echo "-attack2"; W 60; echo "echo E6B_BEGIN"; echo "screenshot"; W 3
  CLICK; CUR=1; SHOTAT 5; SHOTAT 140; SHOTAT 150; W 400; END E6B; } > $DIST/p12i_e6b.cfg
{ PRE; GIVE1 awp weapon_awp; echo $LOGS; echo "tf_spread_debug 1"; echo "+attack2"; W 1; echo "-attack2"; W 60; echo "echo E6C_BEGIN"
  CLICK; echo "+reload"; W 1; echo "-reload"; W 143; echo "+attack"; W 1; echo "-attack"; CUR=1; SHOTAT 5; SHOTAT 100; SHOTAT 200; W 600; END E6C; } > $DIST/p12i_e6c.cfg

# E7 AWP last round scoped: 9 unscoped shots, zoom, the last shot
{ PRE; GIVE1 awp weapon_awp; echo $LOGS; echo "echo E7_FILL_BEGIN"
  for i in 1 2 3 4 5 6 7 8 9; do CLICK; W 150; done
  echo "echo E7_BEGIN"; echo "+attack2"; W 1; echo "-attack2"; W 60; CLICK; CUR=1; SHOTAT 150; SHOTAT 200; W 500; END E7; } > $DIST/p12i_e7.cfg

# E8 M3
{ PRE; GIVE1 m3 weapon_m3; echo "echo E8A_BEGIN"; echo "screenshot"; W 3; echo "+attack"; W 150; echo "screenshot"; W 150; echo "screenshot"; W 3; echo "-attack"; W 300; echo "echo E8A_DONE"
  echo "echo E8B_BEGIN"; CLICK; W 48; CLICK; W 38; CLICK; W 300; echo "echo E8B_DONE"
  END E8_ab; } > $DIST/p12i_e8_ab.cfg
{ PRE; GIVE1 m3 weapon_m3; echo "echo E8C_BEGIN"; echo "+attack"; W 1; echo "+reload"; W 1; echo "-reload"; W 120; echo "-attack"; W 500; echo "echo E8C_DONE"
  echo "echo E8D_BEGIN"; CLICK; echo "+reload"; W 1; echo "-reload"; W 700; echo "echo E8D_DONE"
  END E8_cd; } > $DIST/p12i_e8_cd.cfg
# E8e: three shots, R, Fire clicked during the first insert, again during after_reload, a fresh click afterwards
{ PRE; GIVE1 m3 weapon_m3; echo "echo E8E_BEGIN"; CLICK; W 100; CLICK; W 100; CLICK; W 150
  echo "+reload"; W 1; echo "-reload"; W 65; echo "echo E8E_FIRE_IN_INSERT"; CLICK; W 40; echo "echo E8E_FIRE_IN_AFTER"; CLICK; W 20; CLICK; W 300
  echo "echo E8E_FRESH_CLICK"; CLICK; W 200; END E8_e; } > $DIST/p12i_e8_e.cfg
# E8f: eight shots, the automatic reload at 1.056 s
{ PRE; GIVE1 m3 weapon_m3; echo "echo E8F_BEGIN"; for i in 1 2 3 4 5 6 7 8; do CLICK; W 110; done; W 400; END E8_f; } > $DIST/p12i_e8_f.cfg

# E9 USP and Colt: ten clicks as fast as possible, Fire held 2 s
for w in usp colt; do
  c=${CODE[$w]}; k=${CLS[$w]}
  { PRE; GIVE1 $c $k; echo "echo E9_${w}_FASTCLICKS"; for i in 1 2 3 4 5 6 7 8 9 10; do echo "+attack"; echo "wait"; echo "-attack"; echo "wait"; done
    W 300; echo "echo E9_${w}_HELD"; echo "+attack"; W 200; echo "-attack"; W 100; END E9_$w; } > $DIST/p12i_e9_$w.cfg
done

# E2 last round: Colt six rounds (0.8 s apart) and the automatic reload
{ PRE; GIVE1 colt-python weapon_coltpython; echo "echo E2_COLT_BEGIN"; for i in 1 2 3 4 5 6; do CLICK; W 80; done; W 500; END E2_colt; } > $DIST/p12i_e2_colt.cfg

# E10 and E11: drain the USP (12 x 6 rounds), dry click, pick up ammo, R; then a shot with no reserve, R at once, nothing at L
{ PRE; GIVE1 hk-usp weapon_hkusp; echo "echo DRAIN_BEGIN"
  echo 'alias c "+attack;wait;-attack;w10;w10;w10;w10;w10"'
  echo 'alias c4 "c;c;c;c"'
  echo 'alias c12 "c4;c4;c4"'
  for i in 1 2 3 4 5 6; do echo "c12"; W 330; done
  echo "echo DRAIN_END"; W 100
  echo "echo E10_BEGIN"; echo "+attack"; W 1; echo "give ammo_45acp"; W 1; echo "+reload"; W 1; echo "-reload"; W 10; echo "-attack"; W 500; echo "echo E10_DONE"
  echo "echo E11_BEGIN"; CLICK; echo "+reload"; W 1; echo "-reload"; W 100; echo "echo E11_AFTER_L"; echo "give ammo_45acp"; W 30; echo "+reload"; W 1; echo "-reload"; W 400; echo "echo E11_DONE"
  END E10; } > $DIST/p12i_e10.cfg

# E12: persistence per weapon: dev state, save, load, a held Fire gives one shot, R queued before a save is not running after the load
for w in usp colt awp m3; do
  c=${CODE[$w]}; k=${CLS[$w]}
  { PRE; GIVE1 $c $k; echo "echo E12_${w}_BEGIN"; echo "tf_dev_trigger"; W 5
    echo "save p12i_$w"; W 100; echo "load p12i_$w"; W 400; echo "sv_cheats 1"; echo "echo E12_${w}_AFTER_LOAD"; echo "tf_dev_trigger"; W 5
    echo "+attack"; W 150; echo "-attack"; W 5; echo "echo E12_${w}_HELD_DONE"
    CLICK; echo "+reload"; W 1; echo "-reload"; W 5; echo "save p12i_${w}q"; W 20; echo "load p12i_${w}q"; W 500; echo "echo E12_${w}_QUEUED_LOAD_DONE"; echo "tf_dev_trigger"; W 5
    END E12_$w; } > $DIST/p12i_e12_$w.cfg
done
# E12 drop and pick up (usp)
{ PRE; GIVE1 hk-usp weapon_hkusp; echo "echo E12D_BEGIN"; echo "tf_dev_trigger"; echo "drop"; W 150; echo "+back"; W 60; echo "-back"; W 100; echo "+forward"; W 80; echo "-forward"; W 100
  echo "tf_dev_trigger"; echo "echo E12D_AFTER_PICKUP"; echo "use weapon_hkusp"; W 100; echo "+attack"; W 100; echo "-attack"; W 50; echo "tf_dev_trigger"; END E12_drop; } > $DIST/p12i_e12_drop.cfg

# E13: give-replace with a queue (AWP -> M3), SP death is covered in the listen server
{ PRE; GIVE1 awp weapon_awp; echo "echo E13_BEGIN"; CLICK; echo "+reload"; W 1; echo "-reload"; W 20; echo "give m3"; W 400; echo "echo E13_AFTER_GIVE"
  echo "+attack"; W 150; echo "-attack"; W 50; echo "tf_dev_trigger"; END E13; } > $DIST/p12i_e13.cfg
echo generated
