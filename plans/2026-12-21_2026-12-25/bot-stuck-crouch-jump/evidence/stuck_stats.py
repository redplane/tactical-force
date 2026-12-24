import re,sys,collections
log=sys.argv[1]
stuck=[];nop=[];tr=collections.defaultdict(list)
for line in open(log,errors='replace'):
    m=re.search(r'TFBOT stuck slot=(\d+) link (-?\d+) -> (-?\d+)(?: pos=\((-?\d+) (-?\d+) (-?\d+)\))?, (?:nudge (\d)|re-planning|jump and strafe)',line)
    if m: stuck.append(m.groups())
    m=re.search(r'TFBOT no-progress slot=(\d+) .*goal=(-?\d+).*links=(\S*) pos=\((-?\d+) (-?\d+) (-?\d+)\)',line)
    if m: nop.append(m.groups())
    m=re.match(r'TFTRACK t=(\d+) slot=(\d+) team=(\d+) role=(\S+) goal=(-?\d+) pos=\((-?\d+) (-?\d+) (-?\d+)\)',line)
    if m:
        t,s,team,role,goal,x,y,z=m.groups(); tr[int(s)].append((int(t),int(x),int(y),int(z),int(goal)))
print('stuck lines (nudges + gave up):',len(stuck),' link given up (re-planning):',sum(1 for l in open(log,errors='replace') if 'TFBOT stuck' in l and 're-planning' in l))
nud=collections.Counter(s[6] for s in stuck if s[6])
print(' nudges by step:',dict(nud))
links=collections.Counter((s[1],s[2]) for s in stuck)
print(' stuck links:',links.most_common(12))
print('no-progress lines:',len(nop))
print(' no-progress links:',collections.Counter(n[2] for n in nop).most_common(10))
# dwell: a bot within 24 u of one spot for >= 10 s on consecutive samples (any reason)
dw=[]
for s,rs in tr.items():
    i=0
    while i<len(rs):
        j=i
        while j+1<len(rs) and rs[j+1][0]-rs[j][0]<=2 and abs(rs[j+1][1]-rs[i][1])<=24 and abs(rs[j+1][2]-rs[i][2])<=24 and abs(rs[j+1][3]-rs[i][3])<=24: j+=1
        if rs[j][0]-rs[i][0]>=10: dw.append((s,rs[i][1],rs[i][2],rs[i][3],rs[j][0]-rs[i][0],rs[i][4]))
        i=j+1
print('dwell >=10 s within 24 u:',len(dw),' samples:',sum(len(v) for v in tr.values()))
cl=collections.Counter((round(d[1]/64)*64,round(d[2]/64)*64) for d in dw)
print(' spots:',cl.most_common(10))
