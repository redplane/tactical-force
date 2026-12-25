import struct
class Bsp:
    def __init__(s,path):
        d=open(path,'rb').read(); s.d=d
        ver=struct.unpack_from('<i',d,0)[0]; assert ver==30
        s.lump=[struct.unpack_from('<ii',d,4+8*i) for i in range(15)]
        o,l=s.lump[1]; s.planes=[struct.unpack_from('<4fi',d,o+20*i) for i in range(l//20)]
        o,l=s.lump[9]; s.clip=[struct.unpack_from('<ihh',d,o+8*i) for i in range(l//8)]
        o,l=s.lump[14]
        s.models=[]
        for i in range(l//64):
            v=struct.unpack_from('<9f4i3i',d,o+64*i); s.models.append(dict(mins=v[0:3],maxs=v[3:6],origin=v[6:9],head=v[9:13]))
        s.ent=d[s.lump[0][0]:s.lump[0][0]+s.lump[0][1]].decode('latin1')
    def contents(s,hull,p,model=0):
        n=s.models[model]['head'][hull]
        pl,clip=s.planes,s.clip
        while n>=0:
            pn,c0,c1=clip[n]; nx,ny,nz,dist,t=pl[pn]
            dd=nx*p[0]+ny*p[1]+nz*p[2]-dist
            n=c0 if dd>=0 else c1
        return n
    def solid(s,hull,p,model=0): return s.contents(hull,p,model)==-2
# hull origin offsets: standing hull1 player origin is box center: floor = origin.z-36 ; duck hull3 origin: floor = origin.z-18
import re
def parse_ents(txt):
    out=[]
    for m in re.finditer(r'\{([^{}]*)\}',txt):
        out.append(dict(re.findall(r'"([^"]*)" "([^"]*)"',m.group(1))))
    return out
class World:
    def __init__(s,path):
        s.b=Bsp(path); s.solids=[]
        for e in parse_ents(s.b.ent):
            c=e.get('classname')
            if c in('func_wall','func_breakable','func_door','func_pushable','func_conveyor') and e.get('model','').startswith('*'):
                if c=='func_door' : continue
                if e.get('rendermode','0')!='0' and e.get('renderamt','255')=='0': continue
                if e.get('solid')=='1' : continue
                o=tuple(float(v) for v in e.get('origin','0 0 0').split())
                s.solids.append((int(e['model'][1:]),o,c))
    def solid(s,hull,p):
        if s.b.solid(hull,p): return True
        for m,o,c in s.solids:
            bb=s.b.models[m]
            if not all(bb['mins'][k]+o[k]-40<=p[k]<=bb['maxs'][k]+o[k]+40 for k in range(3)): continue
            if s.b.solid(hull,(p[0]-o[0],p[1]-o[1],p[2]-o[2]),m): return True
        return False

def _load0(self):
    d=self.d
    o,l=self.lump[5]; self.nodes=[struct.unpack_from('<ihh',d,o+24*i) for i in range(l//24)]
    o,l=self.lump[10]; self.leaf=[struct.unpack_from('<i',d,o+28*i)[0] for i in range(l//28)]
Bsp.load0=_load0
def _c0(self,p,model=0):
    n=self.models[model]['head'][0]
    pl=self.planes
    while n>=0:
        pn,c0,c1=self.nodes[n]; nx,ny,nz,dist,t=pl[pn]
        n=c0 if nx*p[0]+ny*p[1]+nz*p[2]-dist>=0 else c1
    return self.leaf[~n]
Bsp.c0=_c0
def _psolid(self,p):
    if self.b.c0(p)==-2: return True
    for m,o,c in self.solids:
        bb=self.b.models[m]
        if not all(bb['mins'][k]+o[k]-1<=p[k]<=bb['maxs'][k]+o[k]+1 for k in range(3)): continue
        if self.b.c0((p[0]-o[0],p[1]-o[1],p[2]-o[2]),m)==-2: return True
    return False
World.psolid=_psolid
