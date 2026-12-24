from bsp import *
import sys
w=World('../../dist/x64/tactical-force/maps/cs_italy_cz.bsp'); w.b.load0()
def hsupport(x,y,zmax,zmin=0,step=0.25):
    """highest standable origin-floor (feet z) at center (x,y) below zmax: hull1 origin free at f+36 and solid just under"""
    z=zmax+36
    while z>zmin+36:
        if not w.solid(1,(x,y,z)) and w.solid(1,(x,y,z-step)): return round(z-36,2)
        z-=step
    return None
if __name__=='__main__':
    print('hull floors (feet z) y rows x cols')
    xs=list(range(-900,-756,6))
    print('      '+' '.join('%5d'%x for x in xs))
    for y in range(858,822,-2):
        print('%4d  '%y+' '.join('%5s'%(hsupport(x,y,130) if hsupport(x,y,130) is not None else '.') for x in xs))
