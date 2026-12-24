import sys,math
from cmp import parse
g=parse(sys.argv[1])[int(sys.argv[2])]
x,y,z=map(float,sys.argv[3:6])
best=sorted(g['n'].items(),key=lambda kv:math.dist(kv[1][:3],(x,y,z)))[:int(sys.argv[6]) if len(sys.argv)>6 else 5]
for i,n in best:print(i,[round(c) for c in n[:3]],'flags',n[3],'dist',round(math.dist(n[:3],(x,y,z))))
