. /d/big-projects/hl/.tools/p12g/gen_lib.sh
DIST=/d/big-projects/hl/dist/x64/tactical-force
# weapon table: code class
CLS_hk_usp=weapon_hkusp; CLS_colt_python=weapon_coltpython; CLS_awp=weapon_awp; CLS_m3=weapon_m3
# prelude: exact 10 ms frames
PRE() { ALIASES; echo "developer 2"; echo "host_framerate 0.01"; echo "fps_max 100"; echo "sv_cheats 1"; W 300; }
GIVE1() { echo "sv_cheats 1"; echo "give $1"; W 50; echo "sv_cheats 1"; echo "use $2"; W 300; }
USEW() { echo "use $1"; W ${2:-250}; }
# screenshot at n frames after the shot frame (cur = frames elapsed since the shot, set by the caller)
SHOTAT() { local n=$1; [ $n -gt $CUR ] && W $((n-CUR)); echo "screenshot"; CUR=$n; }
