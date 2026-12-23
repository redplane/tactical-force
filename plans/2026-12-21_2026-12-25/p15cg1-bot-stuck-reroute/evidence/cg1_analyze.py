import re,sys
log=sys.argv[1]
rounds=[];tr=[]
for line in open(log,errors='replace'):
    if 'TFROUND start' in line: rounds.append(len(tr))
    m=re.match(r'TFTRACK t=(\d+) slot=(\d+) team=(\d+) role=(\S+) goal=(-?\d+) pos=\((-?\d+) (-?\d+) (-?\d+)\) dist=(-?\d+)',line)
    if m:
        t,s,team,role,goal,x,y,z,d=m.groups()
        tr.append((int(t),int(s),int(team),role,int(goal),int(x),int(y),int(z),int(d)))
print('rounds starts at track idx',rounds,'samples',len(tr))
# per slot (team 1), segments of consecutive samples with dist<300 (allow gaps from death)
from collections import defaultdict
by=defaultdict(list)
for r in tr:
    if r[2]==1: by[r[1]].append(r)
for s,rs in sorted(by.items()):
    best=0;cur=0;lastt=None;segs=[]
    for r in rs:
        if r[8]<300 and r[8]>=0:
            if lastt is not None and r[0]-lastt<=2: cur+=r[0]-lastt
            else: cur=0
            lastt=r[0]
            best=max(best,cur)
        else:
            if cur>0: segs.append(cur)
            cur=0;lastt=None
    print('slot',s,'max consecutive s within 300u of node 221:',best, 'samples',len(rs))
