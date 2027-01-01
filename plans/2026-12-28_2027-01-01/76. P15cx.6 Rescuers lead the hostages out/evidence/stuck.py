import re,sys,collections
f=sys.argv[1]
rnd=0; seq=collections.defaultdict(list)
for l in open(f,encoding='utf-8',errors='replace'):
    m=re.match(r'TFROUND live round=(\d+)',l)
    if m: rnd=int(m.group(1)); continue
    m=re.match(r'TFBOTH rescuer-walk slot=(\d+) route=(\d+) along=([\d.]+)',l)
    if m: seq[(rnd,int(m.group(1)))].append(float(m.group(3)))
for k,v in sorted(seq.items()):
    best=0;run=1;at=None
    for i in range(1,len(v)):
        if abs(v[i]-v[i-1])<0.6: run+=1
        else:
            run=1
        if run>best: best=run;at=v[i]
    print('round %d slot %d: walk lines %d, longest same-along run %d (x5 s) at along=%s, last=%s'%(k[0],k[1],len(v),best,at,v[-1]))
