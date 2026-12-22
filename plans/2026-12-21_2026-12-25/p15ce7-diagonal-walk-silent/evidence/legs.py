import sys,re
leg=None; d={}
for line in open(sys.argv[1],errors='replace'):
    m=re.search(r'CE7 BEGIN (\S+)',line)
    if m: leg=m.group(1); d[leg]=[]; continue
    m=re.search(r'TFSTEP p=(\d+) speed=([\d.]+) played=(\d) fm=(\S+) sm=(\S+) cmd=(\S+)',line)
    if m and leg: d[leg].append((float(m.group(2)),int(m.group(3)),float(m.group(6))))
for k,v in d.items():
    mv=[x for x in v if x[0]>20]
    print(f"{k:28s} calls={len(v):3d} moving={len(mv):3d} max_speed={max([x[0] for x in v] or [0]):6.1f} median_moving={sorted([x[0] for x in mv])[len(mv)//2] if mv else 0:6.1f} cmd={v[len(v)//2][2] if v else 0:6.1f} played={sum(x[1] for x in v)}")
