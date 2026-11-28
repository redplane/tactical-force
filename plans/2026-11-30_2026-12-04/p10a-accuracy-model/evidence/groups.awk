# usage: awk -f groups.awk <log> ; groups server shot lines by weapon, mode, tier
/^TFSPREAD server/ && /spread=/ {
  w=""; mode=""; tier=""; sp=0; dx=0; dy=0; sh=0
  for(i=1;i<=NF;i++){
    split($i,a,"=")
    if(a[1]=="mode") mode=a[2]; else if(a[1]=="tier") tier=a[2];
    else if(a[1]=="spread") sp=a[2]+0; else if(a[1]=="dx") dx=a[2]+0; else if(a[1]=="dy") dy=a[2]+0;
  }
  match($0,/w=[^=]*mode=/); w=substr($0,RSTART+2,RLENGTH-8)
  key=w "|" mode "|" tier
  if (sp==0) { z[key]++; next }
  n[key]++; ssp[key]+=sp; h=sqrt(dx*dx+dy*dy); sq[key]+=h*h; if(h>mx[key]) mx[key]=h
}
END {
  printf "%-14s %-4s %-6s %4s %9s %9s %9s %5s\n","weapon","mode","tier","n","meanSpread","rmsDist","maxDist","zero"
  for(k in n){ split(k,p,"|"); printf "%-14s %-4s %-6s %4d %9.4f %9.4f %9.4f %5d\n",p[1],p[2],p[3],n[k],ssp[k]/n[k],sqrt(sq[k]/n[k]),mx[k],z[k]+0 }
  for(k in z) if(!(k in n)){ split(k,p,"|"); printf "%-14s %-4s %-6s %4d %9s %9s %9s %5d\n",p[1],p[2],p[3],0,"-","-","-",z[k] }
}
