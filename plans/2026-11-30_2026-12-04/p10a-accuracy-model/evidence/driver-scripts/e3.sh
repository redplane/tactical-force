. ./lib.sh
{
HDR; W 60
echo "sv_cheats 1"; echo "god"; echo "notarget"; echo "sv_aim 0"; echo "fps_max 60"; echo "tf_spread_log 1"; echo "tf_spread_debug 1"
echo "impulse 101"; W 20
for wpn in weapon_9mmhandgun weapon_357 weapon_9mmAR weapon_shotgun; do
  echo "$wpn"; W 90
  echo "echo E3_BEGIN $wpn"
  for k in 1 2 3 4 5; do tap attack 120; done
  if [ $wpn = weapon_9mmhandgun ] || [ $wpn = weapon_shotgun ]; then
    echo "echo E3_SEC $wpn"
    for k in 1 2 3 4 5; do tap attack2 120; done
  fi
done
echo "echo E3_END"
echo quit
} | emit p10a_e3
