import re,sys,collections
f=sys.argv[1]
rounds=[]; cur=None
def new(r,t): 
    return {'round':r,'live':t,'end':None,'why':None,'winner':None,'deals':[], 'ambushers':0,'routes':0,'alarms':[],'alarmend':[],'answers':0,'rescued':0,'killed':0,'fires':[],'held':0,'reactions':[],'spots':[], 'hostage_shots':0, 'ambushfire':[], 'dur':None}
for line in open(f,encoding='utf-8',errors='replace'):
    line=line.rstrip()
    m=re.search(r'TFROUND live round=(\d+) .*t=([\d.]+)',line)
    if m:
        cur=new(int(m.group(1)),float(m.group(2))); rounds.append(cur); continue
    if cur is None: continue
    m=re.search(r'TFROUND end winner=(\w+) why=([\w-]+) round=(\d+) .*t=([\d.]+)',line)
    if m:
        cur['winner']=m.group(1); cur['why']=m.group(2); cur['end']=float(m.group(4)); cur['dur']=cur['end']-cur['live']; continue
    if 'TFBOTH split ambushers' in line:
        mm=re.search(r'ambushers=(\d+) routes=(\d+) escort=(\d+) approach=(\d+)',line); cur['ambushers']=int(mm.group(1)); cur['routes']=line.split('routes=')[1].split()[0]; cur['esc']=mm.group(3); cur['app']=mm.group(4)
    elif 'TFBOTH ambush-deal' in line: cur['deals'].append(re.search(r'route=(\d+) weight=([\d.]+) spots=(\d+) preferred=(\d+) bots=(\d+)',line).groups())
    elif 'TFBOTH ambush slot' in line and 'route=' in line and 'sight=' in line:
        mm=re.search(r'slot=(\d+) route=(\d+) kind=(\w+) spot=\d+ dist=([\d.]+) sight=([\d.]+) preferred=(\d)',line); 
        if mm: cur['spots'].append(mm.groups())
    elif 'TFBOTH alarm zone' in line: cur['alarms'].append(line[line.index('zone='):][:80])
    elif 'TFBOTH alarm-end' in line: cur['alarmend'].append(line[line.index('zone='):][:60])
    elif 'TFBOTH answer slot' in line: cur['answers']+=1
    elif 'TFHOSTAGE rescued' in line: cur['rescued']+=1
    elif 'TFHOSTAGE killed' in line: cur['killed']+=1
    elif 'TFBOTH ambush-fire slot' in line:
        mm=re.search(r'dist=([\d.]+) weapon=(\w+) why=(\S+)',line); cur['ambushfire'].append((float(mm.group(1)),mm.group(2),mm.group(3)))
    elif 'TFBOTREACT' in line and 'why-held=ambush' in line: cur['held']+=1
    elif 'TFBOTH hunter slot' in line or 'TFBOTH holder slot' in line: cur.setdefault('oldrole',0); cur['oldrole']+=1
for r in rounds:
    print('--- round',r['round'],'live',r['live'],'end',r['end'],'dur',r['dur'] and round(r['dur'],1),'winner',r['winner'],r['why'],'rescued',r['rescued'],'killed',r['killed'])
    print('  ambushers',r['ambushers'],'routes',r.get('routes'),'escort',r.get('esc'),'approach',r.get('app'),'old-role-lines',r.get('oldrole',0))
    print('  deal(route,weight,spots,pref,bots):',r['deals'])
    sp=r['spots']; 
    if sp: print('  spots: n=%d preferred=%d dist %.1f-%.1f sight max %.1f'%(len(sp),sum(int(s[5]) for s in sp),min(float(s[3]) for s in sp),max(float(s[3]) for s in sp),max(float(s[4]) for s in sp)))
    print('  alarms',len(r['alarms']),r['alarms'],'answers',r['answers'],'alarm-ends',r['alarmend'])
    af=r['ambushfire']
    if af:
        d=collections.defaultdict(list)
        for dist,w,why in af: d[w].append(dist)
        print('  first shots by weapon kind (m):',{k:[round(x,1) for x in v] for k,v in d.items()},'self-defence',sum(1 for a in af if a[2]=='self-defence'))
    print('  shots held by the ambush gate (contact logs):',r['held'])
