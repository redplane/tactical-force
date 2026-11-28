. ./lib.sh
# usage: e4.sh <outname> <weapon cmd> <fire key> <kind tap|burst> <shots per clip> <pause frames> <total per state> [states...]
name=$1; wpn=$2; key=$3; kind=$4; per=$5; pause=$6; total=$7; shift 7
states=${@:-"stand duck walk run air"}
shot() { # one shot (or burst) in the current movement state
  case $kind in tap) tap $key $pause;; burst) hold $key 20; W $pause;; esac
}
{
HDR; W 60
echo "sv_cheats 1"; echo "god"; echo "notarget"; echo "sv_aim 0"; echo "fps_max 60"; echo "tf_spread_log 1"; echo "tf_spread_debug 1"
echo "impulse 101"; W 20
echo "$wpn"; W 100
for st in $states; do
  echo "echo E4_STATE $st $wpn $key"
  n=0
  while [ $n -lt $total ]; do
    case $st in duck) echo "+duck"; W 30;; walk) echo "+speed";; esac
    for ((k=0;k<per;k++)); do
      case $st in
        stand|duck) shot;;
        walk|run) if ((k%2==0)); then echo "+forward"; W 25; shot; echo "-forward"; else echo "+back"; W 25; shot; echo "-back"; fi; W 30;;
        air) echo "+jump"; W 1; echo "-jump"; W 14; shot; W 70;;
      esac
    done
    case $st in duck) echo "-duck"; W 20;; walk) echo "-speed";; esac
    n=$((n+per))
    echo "impulse 101"; W 5; echo "+reload"; W 1; echo "-reload"; W 200
  done
done
echo "echo E4_END"
echo quit
} | emit $name
