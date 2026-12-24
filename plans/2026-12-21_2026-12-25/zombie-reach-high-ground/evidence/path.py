import sys,heapq,math
from cmp import parse
d=parse(sys.argv[1]); mesh=d[1]; pwf=d[0]
def adj(g):
    a={}
    for (f,t,fl,dv) in g['l']: a.setdefault(f,[]).append((t,fl,dv))
    return a
def path(g,a,s,t):
    # dijkstra by length, crouch-jump cost 300
    dist={s:0};prev={};pq=[(0,s)]
    while pq:
        dd,u=heapq.heappop(pq)
        if u==t:break
        if dd>dist[u]:continue
        for v,fl,dv in a.get(u,[]):
            p,q=g['n'][u],g['n'][v]
            w=math.dist(p[:3],q[:3])+(300 if fl&4 else 100 if fl&1 else 0)
            if dd+w<dist.get(v,1e18):dist[v]=dd+w;prev[v]=(u,fl,dv);heapq.heappush(pq,(dd+w,v))
    if t not in prev and s!=t:return None
    out=[];x=t
    while x!=s:
        u,fl,dv=prev[x];out.append((u,x,fl,dv));x=u
    return out[::-1]
if __name__=='__main__':
    g=mesh if sys.argv[2]=='mesh' else pwf
    a=adj(g)
    s=int(sys.argv[3]);t=int(sys.argv[4])
    p=path(g,a,s,t)
    if not p:print('no path');sys.exit()
    for u,v,fl,dv in p:
        n=g['n'][v]
        if fl or dv: print(u,'->',v,'flags',fl,'derived',dv,[round(c) for c in n[:3]])
    print('len',len(p),'dest',g['n'][t][:3])
