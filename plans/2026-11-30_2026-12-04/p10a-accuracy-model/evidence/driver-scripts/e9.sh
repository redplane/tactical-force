. ./lib.sh
# E9: same burst at several fps. usage: e9.sh <fps>
fps=$1
{
W 60
echo "sv_cheats 1"; echo "god"; echo "sv_aim 0"; echo "tf_spread_log 1"; echo "tf_spread_debug 1"
echo "impulse 101"; W 20
echo "weapon_9mmAR"; W 100
echo "fps_max $fps"; W $((fps*2))
echo "echo E9_BEGIN fps=$fps mp5"
hold attack $((fps*3/2)); W $((fps*2))
echo "weapon_9mmhandgun"; W $((fps*2))
echo "echo E9_BEGIN fps=$fps glocksec"
hold attack2 $((fps*3)); W $((fps*2))
echo "echo E9_END"
echo quit
} | emit p10a_e9_$fps
