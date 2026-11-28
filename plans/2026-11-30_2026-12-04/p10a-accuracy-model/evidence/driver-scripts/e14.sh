. ./lib.sh
# E14: every non-bullet weapon fired once (and the MP5 grenade launcher)
{
W 60
echo "sv_cheats 1"; echo "god"; echo "sv_aim 0"; echo "fps_max 60"; echo "tf_spread_log 1"
echo "impulse 101"; W 20
for w in weapon_crowbar weapon_handgrenade weapon_snark weapon_tripmine weapon_satchel weapon_egon weapon_gauss weapon_crossbow weapon_rpg weapon_hornetgun; do
  echo "$w"; W 120; echo "echo E14_FIRE $w"; hold attack 20; W 100
done
echo "weapon_9mmAR"; W 100; echo "echo E14_FIRE mp5grenade"; hold attack2 10; W 150
echo "echo E14_END"
echo quit
} | emit p10a_e14
