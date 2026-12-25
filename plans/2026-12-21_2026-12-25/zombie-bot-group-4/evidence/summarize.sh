#!/bin/bash
# summarize a host log: group size distribution and arrival. usage: summarize.sh <host.log>
f=$1
grep "TFBOTZ group id=" $f | grep -v "spot=-1" | sed -E 's/.*bots=([0-9,]+) spot.*/\1/' | awk -F, '{c[NF]++} END{for(k=1;k<=4;k++) printf "groups of %d: %d\n",k,c[k]+0}'
grep "TFBOTZ group id=" $f | grep "spot=-1" | wc -l | sed 's/^/groups with no spot: /'
grep "TFBOTZ countdown-end" $f | grep -v "members=0 " | awk '{for(i=1;i<=NF;i++){split($i,a,"="); v[a[1]]=a[2]} m+=v["members"]; at+=v["members-at-spot"]; st+=v["strict-at-place"]; ns+=v["no-spot"]; printf "round members=%s at-spot=%s no-spot=%s percent=%s\n",v["members"],v["members-at-spot"],v["no-spot"],v["percent"]} END{printf "TOTAL members-with-spot=%d at-place=%d (%.0f%%) strict=%d no-spot=%d\n",m,at,100*at/m,st,ns}'
