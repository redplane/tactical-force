import re,sys,collections
f=sys.argv[1]
rounds=[];cur=None
def new(r,t): return dict(round=r,live=t,end=None,why=None,winner=None,spots=[],routes='',ghostfree=0,hunter=0,hostages=[],at30=[],closest=None,near=0,wentlines=0,swings=0,stats=None,alarms=0,answers=0,knife=0,behind=0,ambhits=0,rescued=0,killed=0,hold=collections.Counter(),sfhit=0,waits=0,oldrole=0,swinglines=0)
for line in open(f,encoding='utf-8',errors='replace'):
    line=line.rstrip()
    m=re.search(r'TFROUND live round=(\d+) .*t=([\d.]+)',line)
    if m: cur=new(int(m.group(1)),float(m.group(2)));rounds.append(cur);continue
    if cur is None: continue
    m=re.search(r'TFROUND end winner=(\w+) why=([\w-]+) round=(\d+) .*t=([\d.]+)',line)
    if m: cur['winner'],cur['why'],cur['end']=m.group(1),m.group(2),float(m.group(4));continue
    if 'TFBOTH split ambushers' in line: cur['routes']=line[line.index('ambushers'):]
    elif 'TFBOTH ambush slot' in line and 'sight=' in line: cur['spots'].append(line)
    elif 'ghost-free=1' in line: cur['ghostfree']+=1
    elif 'TFGHOST at30-closest' in line: cur['closest']=float(re.search(r'dist-hostage-start=([-\d.]+)',line).group(1))
    elif 'TFGHOST at30 slot' in line: cur['at30'].append(float(re.search(r'dist-hostage-start=([-\d.]+)',line).group(1)))
    elif 'TFBOT ghost-hostage' in line and 'near=1' in line: cur['near']+=1; cur['hostages'].append(line[line.index('slot='):][:140])
    elif 'TFBOT ghost-target' in line and 'hostage-near' in line: cur['wentlines']+=1
    elif 'TFBOT ghost-hostage' in line and 'action=swing' in line: cur['swinglines']+=1
    elif 'TFGHOST hostage-stats' in line: cur['stats']=line[line.index('round='):]
    elif 'TFBOTH alarm zone' in line: cur['alarms']+=1
    elif 'TFBOTH answer slot' in line: cur['answers']+=1
    elif 'TFGHOST knife' in line:
        cur['knife']+=1
        if 'behind=1' in line: cur['behind']+=1
    elif 'ghost-ambush-hit' in line: cur['ambhits']+=1
    elif 'TFHOSTAGE rescued' in line: cur['rescued']+=1
    elif 'TFHOSTAGE killed' in line: cur['killed']+=1
    elif 'TFBOTH hunter slot' in line or 'TFBOTH holder slot' in line or 'source=start' in line: cur['oldrole']+=1
for r in rounds:
    print('--- round',r['round'],'dur',r['end'] and round(r['end']-r['live'],1),'winner',r['winner'],r['why'],'rescued',r['rescued'],'killed',r['killed'])
    print('  ',r['routes'])
    print('   spots',len(r['spots']),'ghost-free',r['ghostfree'],'old-role/start-hunt lines',r['oldrole'])
    print('   at30 closest %s m; per ghost %s'%(r['closest'],r['at30']))
    print('   near-events(log)',r['near'],'target-hostage-near',r['wentlines'],'swing lines',r['swinglines'],'| stats:',r['stats'])
    print('   alarms',r['alarms'],'answers',r['answers'],'| knife hits',r['knife'],'from-behind',r['behind'],'ambush-hit lines',r['ambhits'])
    for h in r['hostages'][:6]: print('     ',h)
