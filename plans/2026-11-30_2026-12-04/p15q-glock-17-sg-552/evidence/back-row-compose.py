import numpy as np, math, sys
def M(o,a):
    p,y,r=[math.radians(v) for v in a]
    sp,cp,sy,cy,sr,cr=math.sin(p),math.cos(p),math.sin(y),math.cos(y),math.sin(r),math.cos(r)
    f=[cp*cy,cp*sy,-sp]; l=[sr*sp*cy-cr*sy,sr*sp*sy+cr*cy,sr*cp]; u=[cr*sp*cy+sr*sy,cr*sp*sy-sr*cy,cr*cp]
    m=np.eye(4); m[:3,0]=f; m[:3,1]=l; m[:3,2]=u; m[:3,3]=o; return m
def A(m):
    f=m[:3,0]; l=m[:3,1]; u=m[:3,2]
    return [math.degrees(math.asin(max(-1,min(1,-f[2])))), math.degrees(math.atan2(f[1],f[0])), math.degrees(math.atan2(l[2],u[2]))], list(m[:3,3])
def Rz(deg):
    t=math.radians(deg); m=np.eye(4); m[0,0]=m[1,1]=math.cos(t); m[0,1]=-math.sin(t); m[1,0]=math.sin(t); return m
def Rx(deg):
    t=math.radians(deg); m=np.eye(4); m[1,1]=m[2,2]=math.cos(t); m[1,2]=-math.sin(t); m[2,1]=math.sin(t); return m
# sanity: round trip
m=M([1,2,3],[10,20,30]); print('rt',A(m))
Pak=M([-4.0,-41.4,-57.5],[4.0,-0.8,-71.7]); Gak=M([-5.2,-49.0,49.7],[-3.7,-3.7,-170.2]); Gsg=M([-1.8,4.6,1.6],[-88.2,-144.9,-38.9])
for name,F in [('flipz',Rz(180)),('none',np.eye(4)),('flipx',Rx(180)),('flipzx',Rz(180)@Rx(180))]:
    P=Pak@np.linalg.inv(Gak)@F@Gsg
    a,o=A(P); print(name,'"%.1f %.1f %.1f"'%tuple(o),'"%.1f %.1f %.1f"'%tuple(a))
