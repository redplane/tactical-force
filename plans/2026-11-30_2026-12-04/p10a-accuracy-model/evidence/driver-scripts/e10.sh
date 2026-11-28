. ./lib.sh
# E10: resets and dry click, SP
{
W 60
echo "sv_cheats 1"; echo "god"; echo "sv_aim 0"; echo "fps_max 60"; echo "tf_spread_log 1"; echo "tf_spread_debug 1"
echo "impulse 101"; W 20
echo "weapon_9mmhandgun"; W 100
echo "echo E10_SWITCH"; echo "weapon_9mmAR"; W 100; echo "weapon_9mmhandgun"; W 100
echo "echo E10_FIRE_THEN_RELOAD"; hold attack2 90; W 6; echo "+reload"; W 1; echo "-reload"; W 150; tap attack2 60
echo "echo E10_FIRE_THEN_SWITCH"; hold attack2 90; echo "weapon_357"; W 100; echo "weapon_9mmhandgun"; W 100; tap attack2 60
echo "echo E10_DRYCLICK"; echo "weapon_9mmAR"; W 100; hold attack 330
echo "echo E10_DRYCLICK_END"; W 30
echo "echo E10_SAVELOAD"; echo "weapon_9mmhandgun"; W 100; hold attack2 60; W 10; echo "save p10a"; W 60; echo "load p10a"; W 300
echo "tf_spread_log 1"; tap attack2 30
echo "echo E10_END"
echo quit
} | emit p10a_e10
