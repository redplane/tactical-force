. ./lib.sh
seq_B() { # one pass of the client B sequence
  echo "weapon_9mmAR"; W 100
  for k in 1 2 3; do hold attack 30; W 90; done
  echo "+forward"; W 20; hold attack 30; echo "-forward"; W 60
  echo "+back"; W 20; hold attack 30; echo "-back"; W 60
  echo "+jump"; W 1; echo "-jump"; W 10; hold attack 25; W 90
  echo "+duck"; W 30; hold attack 30; echo "-duck"; W 60
  echo "weapon_9mmhandgun"; W 100
  hold attack2 120; W 60
  echo "weapon_357"; W 100
  for k in 1 2 3; do tap attack 60; done
  echo "+attack2"; W 1; echo "-attack2"; W 40
  for k in 1 2 3; do tap attack 60; done
  echo "+attack2"; W 1; echo "-attack2"; W 40
  echo "weapon_shotgun"; W 100
  for k in 1 2; do tap attack 70; done; tap attack2 100
}
EMIT_DIR=/d/big-projects/hl/.tools/p10a/client2/tactical-force
{
W 1000
echo "god"; echo "impulse 101"; echo "tf_spread_debug 1"; echo "fps_max 60"; echo "cl_lw 1"; W 30
echo "echo B_P1_BEGIN"; seq_B
echo "echo B_P1_SHOT"; W 30; echo "snapshot"; W 30
echo "impulse 101"; echo "cl_lw 0"; W 60
echo "echo B_P2_BEGIN"; seq_B
echo "echo B_P2_SHOT"; echo "weapon_9mmAR"; W 60; hold attack 20; W 5; echo "snapshot"; W 30
echo "echo B_END"
echo quit
} | emit p10a_B
EMIT_DIR=/d/big-projects/hl/dist/x64/tactical-force
{
W 3200
echo "god"; echo "impulse 101"; echo "tf_spread_log 1"; echo "tf_spread_debug 1"; echo "fps_max 60"
echo "echo A_BEGIN"
for r in 1 2 3 4 5 6 7 8 9 10 11 12 13 14; do
  echo "weapon_9mmhandgun"; W 100; hold attack2 150; W 30
  echo "weapon_9mmAR"; W 100; hold attack 50; W 40; echo "+forward"; W 20; hold attack 40; echo "-forward"; W 40
  echo "impulse 101"
done
echo "echo A_END"
W 1200
echo quit
} | emit p10a_A
