"""Balcony occupancy per round from a run_rounds log. usage: occ.py <host.log> [x0 y0 x1 y1 zmin]  (default cs_italy_cz west balcony deck)"""
import re, sys
log = sys.argv[1]
box = [float(v) for v in sys.argv[2:7]] if len(sys.argv) >= 7 else [-1130, 600, -600, 850, 150]
rounds = {}
cur = None
ev = {}
for ln in open(log, encoding='latin1'):
    m = re.search(r'===S-(\d+)-(\d+)', ln)
    if m:
        cur = (int(m.group(1)), int(m.group(2)))
        rounds.setdefault(cur[0], {})[cur[1]] = [0, 0]
        continue
    m = re.search(r'===ROUND-(\d+)', ln)
    if m:
        cur = None
        r = int(m.group(1)); ev[r] = dict(plan_best=0, plan_near=0, upgrade_cd=0, upgrade_live=0, giveup=0, trips=0, arrived=0, gaveup=0, infected=0, killed=0, tries=0, landed=0, short=0, wedge=0, overrun=0, stop=0)
        curev = ev[r]
        continue
    if cur is not None:
        m = re.search(r'TFBOTZTEST status bot=\d+ .*role=(\w+).* pos=(-?\d+),(-?\d+),(-?\d+) ', ln)
        if m:
            x, y, z = float(m.group(2)), float(m.group(3)), float(m.group(4))
            d = rounds[cur[0]][cur[1]]
            d[1] += 1
            if box[0] <= x <= box[2] and box[1] <= y <= box[3] and z - 36 >= box[4]:
                d[0] += 1
            continue
    if ev:
        e = ev[max(ev)]
        if 'TFBOTZ plan bot' in ln:
            e['plan_best' if 'pass=best' in ln else 'plan_near'] += 1
        elif 'TFBOTZ upgrade group' in ln:
            e['upgrade_live' if 'phase=live' in ln else 'upgrade_cd'] += 1
        elif 'TFBOTZ giveup' in ln:
            e['giveup'] += 1
        elif 'TFBOTZ stop bot' in ln:
            e['stop'] += 1
        elif 'TFCLIMB trip' in ln:
            e['trips'] += 1
            for k in ('arrived', 'gaveup', 'infected', 'killed'):
                if 'result=' + k in ln:
                    e[k] += 1
        elif 'TFCLIMB try' in ln:
            e['tries'] += 1
            for k in ('landed', 'short', 'wedge', 'overrun'):
                if 'result=' + k in ln:
                    e[k] += 1
print('round  on-deck@0 @15 @45  (of humans)  plan best/near  upgrade cd/live  giveup stop  trips arr/gave/inf/kill  tries land/short/wedge/over')
tot = [0, 0, 0]
for r in sorted(rounds):
    s = rounds[r]
    e = ev.get(r, {})
    a = [s.get(k, [0, 0]) for k in (0, 15, 45)]
    for i in range(3):
        tot[i] += a[i][0]
    print('%3d    %2d/%-2d %2d/%-2d %2d/%-2d     %d/%d  %d/%d  %d  %d   %d/%d/%d/%d  %d/%d/%d/%d' % (r, a[0][0], a[0][1], a[1][0], a[1][1], a[2][0], a[2][1], e.get('plan_best', 0), e.get('plan_near', 0), e.get('upgrade_cd', 0), e.get('upgrade_live', 0), e.get('giveup', 0), e.get('stop', 0),
        e.get('arrived', 0), e.get('gaveup', 0), e.get('infected', 0), e.get('killed', 0), e.get('landed', 0), e.get('short', 0), e.get('wedge', 0), e.get('overrun', 0)))
n = max(1, len(rounds))
print('mean on deck: @0 %.2f  @15 %.2f  @45 %.2f over %d rounds' % (tot[0] / n, tot[1] / n, tot[2] / n, len(rounds)))
