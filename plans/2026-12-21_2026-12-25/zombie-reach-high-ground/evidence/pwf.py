import struct,sys
def load(p):
    d=open(p,'rb').read()
    n=struct.unpack_from('<i',d,12)[0]
    nodes=[]
    for i in range(n):
        r=d[80+i*204:80+(i+1)*204]
        fl=struct.unpack_from('<I',r,4)[0]
        x,y,z,rad=struct.unpack_from('<4f',r,8)
        links=[]
        for s in range(8):
            to=struct.unpack_from('<h',r,40+s*2)[0]
            if to<0: continue
            lf=struct.unpack_from('<H',r,56+s*2)[0]
            dist=struct.unpack_from('<i',r,168+s*4)[0]
            links.append((to,lf,dist))
        nodes.append(dict(i=i,fl=fl,pos=(x,y,z),links=links,rad=rad))
    return nodes
if __name__=='__main__':
    nodes=load(sys.argv[1])
    print(len(nodes))
    # undirected comps and directed reach from node 0 etc
    from collections import defaultdict
    adj=defaultdict(set)
    for n in nodes:
        for to,lf,d in n['links']: adj[n['i']].add(to)
    # SCC via simple tarjan
    sys.setrecursionlimit(10000)
    idx={};low={};st=[];on=set();comp={};c=0;cnt=[0]
    def sc(v):
        idx[v]=low[v]=cnt[0];cnt[0]+=1;st.append(v);on.add(v)
        for w in adj[v]:
            if w not in idx: sc(w);low[v]=min(low[v],low[w])
            elif w in on: low[v]=min(low[v],idx[w])
        if low[v]==idx[v]:
            global_c=len(set(comp.values()))
            while True:
                w=st.pop();on.discard(w);comp[w]=global_c
                if w==v:break
    for n in nodes:
        if n['i'] not in idx: sc(n['i'])
    from collections import Counter
    cc=Counter(comp.values())
    print('SCCs',sorted(cc.values(),reverse=True)[:10])
    big=cc.most_common(1)[0][0]
    for n in nodes:
        if comp[n['i']]!=big:
            print('off-main',n['i'],[round(v) for v in n['pos']],hex(n['fl']),'comp',comp[n['i']],'size',cc[comp[n['i']]])
