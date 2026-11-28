# pairs each "TFCROSS shot" line (circle drawn the frame before the shot, last_spread = that shot spread) with the next
# "TFSPREAD server" shot line of the same spread, and reports the share of shots inside the circle per weapon/mode/tier
/^TFSPREAD server/ && /spread=/ {
  nsp++
  match($0,/w=[^=]*mode=/); w[nsp]=substr($0,RSTART+2,RLENGTH-8)
  for(i=1;i<=NF;i++){ split($i,a,"="); if(a[1]=="tier") tier[nsp]=a[2]; if(a[1]=="mode") mode[nsp]=a[2]; if(a[1]=="dx") dx[nsp]=a[2]+0; if(a[1]=="dy") dy[nsp]=a[2]+0; if(a[1]=="spread") sp[nsp]=a[2]+0 }
}
/^TFCROSS shot/ { nc++; for(i=1;i<=NF;i++){ split($i,a,"="); if(a[1]=="circle_tan") ct[nc]=a[2]+0; if(a[1]=="last_spread") ls[nc]=a[2]+0 } }
END {
  j=1; paired=0
  for(c=1;c<=nc;c++){
    f=0
    for(t=j;t<=j+4 && t<=nsp;t++){ d=sp[t]-ls[c]; if(d<0)d=-d; if(d<0.00015){ f=t; break } }
    if(!f) continue
    j=f+1; paired++
    k=w[f] "|" mode[f] "|" tier[f]
    tot[k]++; h=sqrt(dx[f]*dx[f]+dy[f]*dy[f]); if (h <= ct[c] + 1e-9) inside[k]++
    if (ct[c] + 1e-9 < sp[f]) below[k]++
  }
  printf "shots with spread: %d, TFCROSS lines: %d, paired: %d\n", nsp, nc, paired
  printf "%-14s %-4s %-6s %4s %7s %9s\n","weapon","mode","tier","n","inside%","circle<spr"
  for(k in tot){ split(k,p,"|"); printf "%-14s %-4s %-6s %4d %6.1f%% %9d\n",p[1],p[2],p[3],tot[k],100*inside[k]/tot[k],below[k]+0 }
}
