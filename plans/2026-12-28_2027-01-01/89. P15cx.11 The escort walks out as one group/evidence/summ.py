import sys,re,subprocess,collections
def rounds(path):
    out=subprocess.run(['python','-I','.tools/scratch2/tally_rescue.py',path],capture_output=True,text=True).stdout
    r=[]
    for l in out.split('\n'):
        m=re.match(r'--- round (\d+) \(players (\d+)\)\s+(\w+) won by ([\w-]+)\s+(\d+) s',l)
        if m and m.group(2)=='10': r.append((m.group(3),m.group(4),int(m.group(5))))
    return r
tot=collections.Counter(); why=collections.Counter()
for p in sys.argv[1:]:
    rs=rounds(p)
    print(p.split('/')[-1], [(w[0],w[1]) for w in rs])
    for w,y,t in rs:
        tot[w]+=1; why[(w,y)]+=1
n=sum(tot.values()); sf=tot['sf']; dec=tot['sf']+tot['rebel']
print('rounds',n,'sf',sf,'rebel',tot['rebel'],'draw',tot['draw'],'SF rate of decided %.0f%%'%(100*sf/dec if dec else 0)); print(dict(why))
