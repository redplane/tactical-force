"""Offline crouch-jump onto the cs_italy_cz barrel (node 481 -> 482) against the BSP clip hulls: a pmove-like integration (60 Hz, gravity 800, jump
268.3 u/s, the duck in the air lifts the feet 18 u at once: hull 3 with the same origin). Take-off on the kerb (feet z 8) at (x, y) with horizontal speed v
toward the barrel node (-884, 848); a horizontal move into solid stops the horizontal speed (a face), a vertical move into solid going down is a landing.
Prints, per speed, the take-off x range (along y = 852) that lands on the barrel top (feet >= 68)."""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bsp import *
w = World(sys.argv[1])
G, V0, DT = 800.0, 268.3, 1.0 / 60.0
TX, TY = -884.0, 848.0

def trial(x, y, v, duck_delay=1):
    ox, oy, oz = x, y, 8.0 + 36.0       # standing origin on the kerb
    hull = 1
    dx, dy = TX - x, TY - y
    L = math.hypot(dx, dy)
    vx, vy, vz = v * dx / L, v * dy / L, V0
    for f in range(120):
        if f == duck_delay and hull == 1:
            hull = 3                     # air duck: hull 3, origin kept, feet = origin - 18
        nz = oz + vz * DT - 0.5 * G * DT * DT
        vz -= G * DT
        # horizontal first
        nx, ny = ox + vx * DT, oy + vy * DT
        if w.solid(hull, (nx, ny, oz)):
            vx = vy = 0.0
            nx, ny = ox, oy
        ox, oy = nx, ny
        if w.solid(hull, (ox, oy, nz)):
            if vz < 0:
                feet = oz - (18 if hull == 3 else 36)
                return feet
            vz = 0.0
            nz = oz
        oz = nz
    return None

ys = [float(a) for a in os.environ.get("SIM_YS", "852,860").split(",")]
for v in [float(a) for a in os.environ.get("SIM_VS", "45,60,75,90,105,120,135,147.5").split(",")]:
    for y in ys:
        ok = []
        for xi in range(-862, -760, 1):
            f = trial(float(xi), y, float(v))
            if f is not None and f >= 68:
                ok.append(xi)
        rng = '%d..%d (%d u)' % (ok[-1], ok[0], len(ok)) if ok else 'none'
        print('v=%5.1f y=%d: lands on the barrel from feet x %s' % (v, y, rng))
print('delayed duck (2 frames late) at 90 u/s, y 852:', [xi for xi in range(-862, -760) if (trial(float(xi), 852.0, 90.0, 3) or 0) >= 68][:1], '...')
