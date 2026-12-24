import sys,re,math
def parse(log):
    dumps=[];cur=None
    for ln in open(log,errors='ignore'):
        if ln.startswith('ZRDUMP source'): cur={'n':{},'l':[]};dumps.append(cur)
        elif ln.startswith('ZRN') and cur is not None:
            p=ln.split();cur['n'][int(p[1])]=(float(p[2]),float(p[3]),float(p[4]),int(p[5]),p[6])
        elif ln.startswith('ZRL') and cur is not None:
            p=ln.split();cur['l'].append((int(p[1]),int(p[2]),int(p[3]),int(p[4])))
    return dumps
if __name__=='__main__':
    d=parse(sys.argv[1]); pwf,mesh=d[0],d[1]
    R=float(sys.argv[2]) if len(sys.argv)>2 else 100
    unc=[]
    for i,(x,y,z,f,pt) in mesh['n'].items():
        best=1e9
        for j,(a,b,c,g,q) in pwf['n'].items():
            if abs(c-z)<=50:
                h=math.hypot(a-x,b-y)
                if h<best:best=h
        if best>R: unc.append((i,x,y,z,best))
    print(len(mesh['n']),'mesh nodes,',len(unc),'with no pwf node within',R,'u horizontally and 50 u vertically')
    zs=sorted(set(round(u[3]) for u in unc))
    for u in sorted(unc,key=lambda u:-u[3]): print(u[0],round(u[1]),round(u[2]),round(u[3]),'d=%d'%u[4])
