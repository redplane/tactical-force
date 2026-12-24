import sys,math
from cmp import parse
d=parse(sys.argv[1]);pwf,mesh=d[0],d[1]
out=[]
for i,(x,y,z,f,pt) in mesh['n'].items():
    if pt!='part=0':continue
    # nearest pwf node by 3D-ish: horizontal within 160 
    near=[(math.hypot(a-x,b-y),c) for (a,b,c,g,q) in pwf['n'].values() if math.hypot(a-x,b-y)<=160]
    if not near: continue
    # is there a pwf node at the same height (within 40)? if not, record the closest below/above
    same=[n for n in near if abs(n[1]-z)<=40]
    if same: continue
    lo=min(near,key=lambda n:abs(n[1]-z))
    out.append((z-lo[1],i,x,y,z))
out.sort(reverse=True)
print(len(out))
for dz,i,x,y,z in out: print(i,round(x),round(y),round(z),'above-nearest-pwf-by',round(dz))
