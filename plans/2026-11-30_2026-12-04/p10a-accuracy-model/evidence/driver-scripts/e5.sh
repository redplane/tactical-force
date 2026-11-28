. ./lib.sh
# usage: e5.sh name weapon key holdframes firstprobe
name=$1; wpn=$2; key=$3; hf=$4; fp=${5:-12}
{
W 60
echo "sv_cheats 1"; echo "god"; echo "sv_aim 0"; echo "fps_max 60"; echo "tf_spread_log 1"; echo "tf_spread_debug 1"
echo "impulse 101"; W 20
echo "$wpn"; W 100
for d in $fp 36 60 200; do
  echo "echo E5_BURST $wpn $key probe_after_frames=$d"
  hold $key $hf
  W $d; echo "echo E5_PROBE"; tap $key 1
  W 240
  echo "impulse 101"; W 5; echo "+reload"; W 1; echo "-reload"; W 200
done
echo "echo E5_END"
echo quit
} | emit $name
