import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bsp import *
w = World(sys.argv[1])
# standing hull (1): origin = feet + 36. For each (x, y) the highest feet z in [-8, 120] where the hull is free and solid 0.25 u below
def floor_at(x, y, hull=1, off=36, zmax=120):
    z = zmax
    while z > -8:
        if not w.solid(hull, (x, y, z + off)) and w.solid(hull, (x, y, z + off - 0.25)):
            return z
        z -= 0.25
    return None
print('feet floor (standing hull centre) around the barrel; rows y, cols x')
xs = list(range(-940, -812, 4))
print('y\\x  ' + ' '.join('%4d' % x for x in xs))
for y in range(900, 800, -4):
    row = []
    for x in xs:
        f = floor_at(x, y)
        row.append('%4s' % ('.' if f is None else int(round(f))))
    print('%4d ' % y + ' '.join(row))
