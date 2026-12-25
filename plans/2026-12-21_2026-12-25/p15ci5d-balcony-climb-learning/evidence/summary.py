"""Per trial and bot after link 481 -> 482 starts: the first jump's direction, the wedge, how it got out (second hop within 0.5 s, the stuck nudge, or not),
the no-progress report, the deck time (origin z >= 190), the link-start position. usage: summary.py <log>"""
import re, sys
from collections import defaultdict
log = sys.argv[1]
trial = None
data = defaultdict(lambda: dict(on=False, start=None, pos=[], ev=[]))
order = []
for ln in open(log, encoding='latin1'):
    m = re.search(r'===TRIAL r=(\d+)', ln)
    if m:
        trial = int(m.group(1))
        continue
    if trial is None:
        continue
    m = re.search(r'TFBOT link slot=(\d+) style=crouchjump node=482 origin=\((-?\d+) (-?\d+) (-?\d+)\)', ln)
    if m:
        d = data[(trial, int(m.group(1)))]
        if not d['on']:
            d['on'] = True
            d['start'] = (int(m.group(2)), int(m.group(3)))
            order.append((trial, int(m.group(1))))
        continue
    m = re.search(r'TFBOTZTEST status bot=(\d+) .* pos=(-?\d+),(-?\d+),(-?\d+) ducking=(\d)', ln)
    if m:
        d = data[(trial, int(m.group(1)))]
        if d['on']:
            d['pos'].append((int(m.group(2)), int(m.group(3)), int(m.group(4)), int(m.group(5))))
        continue
    m = re.search(r'TFBOT (stuck|no-progress) slot=(\d+).*?link[s]?[ =](\d+) ?-> ?(\d+)', ln)
    if m:
        d = data[(trial, int(m.group(2)))]
        if d['on']:
            d['ev'].append((len(d['pos']), m.group(1), int(m.group(3)), int(m.group(4))))
    m = re.search(r'TFBOT (?:stuck slot=(\d+) link (\d+) -> (\d+), re-planning)', ln)
    if m:
        d = data[(trial, int(m.group(1)))]
        d['ev'].append((len(d['pos']), 'replan', int(m.group(2)), int(m.group(3))))
tot = defaultdict(int)
for key in order:
    d = data[key]
    p = d['pos']
    if len(p) < 12:
        continue
    dx = p[10][0] - p[0][0]
    dy = p[10][1] - p[0][1]
    wedge_i = next((i for i in range(len(p)) if p[i][0] in (-856, -857, -858) and p[i][1] <= 851 and 55 <= p[i][2] <= 76 and p[i][3] == 1 and i + 6 < len(p) and abs(p[i + 6][2] - p[i][2]) <= 2), None)
    deck_i = next((i for i in range(len(p)) if p[i][2] >= 190 and p[i][1] < 845), None)
    barrel_first = next((i for i in range(len(p)) if p[i][0] <= -864 and 85 <= p[i][2] <= 89 and p[i][3] == 1), None)
    out = 'none'
    if wedge_i is not None:
        nxt = next((i for i in range(wedge_i + 1, len(p)) if p[i][2] - p[wedge_i][2] >= 8), None)
        if nxt is None:
            out = 'stayed'
        else:
            nudged = any(e[1] == 'stuck' and wedge_i <= e[0] <= nxt + 2 for e in d['ev'])
            out = 'nudge' if nudged else ('hop' if nxt - wedge_i <= 30 else 'later')
    np_ = [e for e in d['ev'] if e[1] == 'no-progress']
    rp = [e for e in d['ev'] if e[1] == 'replan']
    tot['n'] += 1
    tot['south'] += 1 if abs(dx) <= 3 and dy < -8 else 0
    tot['wedge'] += 1 if wedge_i is not None else 0
    tot['out-' + out] += 1
    tot['deck'] += 1 if deck_i is not None else 0
    tot['noprogress'] += 1 if np_ else 0
    tot['stuck-replan'] += 1 if rp else 0
    print('r=%d bot=%d link-start=%s first10 d=(%d,%d) wedge=%s out=%s deck=%s no-progress=%s replan=%s' % (key[0], key[1], d['start'], dx, dy,
          '%.2fs' % (wedge_i / 60.0) if wedge_i is not None else '-', out, '%.2fs' % (deck_i / 60.0) if deck_i is not None else '-',
          ','.join('%d->%d' % (e[2], e[3]) for e in np_) or '-', ','.join('%d->%d' % (e[2], e[3]) for e in rp) or '-'))
print(dict(tot))
