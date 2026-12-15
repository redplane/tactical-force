#!/bin/bash
export TF_EXPECT_KIND=game
source /d/big-projects/hl-wt/p15bi2/.tools/drv.sh
newrun r_sp
boot host "map fy_dust_c11"
MAXP=1 launch_host
waitlog host "level loaded" 180
sleep 8
send host "quit"; waitstop host 60
sleep 2
collect
