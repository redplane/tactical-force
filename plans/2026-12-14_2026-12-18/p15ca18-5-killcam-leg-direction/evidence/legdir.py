"""Leg swing direction vs movement direction, from TFANIMDBG level-2 lines.
For each drawn player frame pair (same entity, consecutive lines, moving on a run/walk gait), the angle between
the movement direction (origin delta) and the left-foot swing (lf offset delta) is folded to 0..90 degrees.
~0 = the legs stride along the movement (correct), ~90 = the legs stride across it (the body slides sideways).
Usage: legdir.py <engine.log> <killcam play line> <killcam stop line>"""
import sys, re, math
log, a, b = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
rx = re.compile(r"TFANIMDBG t=([0-9.]+) ent=(\d+) local=(\d).* gait=(\w+):[0-9.]+ .*lf=\(([-0-9.]+) ([-0-9.]+) [-0-9.]+\).* org=\(([-0-9.]+) ([-0-9.]+)\)")
last = {}
res = {}
with open(log, errors='replace') as f:
    for n, line in enumerate(f, 1):
        m = rx.search(line)
        if not m:
            continue
        t, ent, gait = float(m.group(1)), int(m.group(2)), m.group(4)
        lf = (float(m.group(5)), float(m.group(6)))
        org = (float(m.group(7)), float(m.group(8)))
        phase = 'killcam' if a <= n <= b else 'live'
        p = last.get(ent)
        last[ent] = (t, lf, org, phase)
        if not p or p[3] != phase or t - p[0] > 0.1 or gait not in ('run', 'walk', 'crouch_aim'):
            continue
        mv = (org[0] - p[2][0], org[1] - p[2][1])
        sw = (lf[0] - p[1][0], lf[1] - p[1][1])
        lm, ls = math.hypot(*mv), math.hypot(*sw)
        if lm < 0.5 or ls < 0.3:
            continue
        cosv = abs((mv[0] * sw[0] + mv[1] * sw[1]) / (lm * ls))
        ang = math.degrees(math.acos(min(1.0, cosv)))
        res.setdefault((phase, ent), []).append(ang)
for k in sorted(res):
    v = sorted(res[k])
    print("%-8s ent=%d frames=%d median=%.0f deg  share>60deg=%.0f%%" % (k[0], k[1], len(v), v[len(v) // 2], 100.0 * sum(1 for x in v if x > 60) / len(v)))
