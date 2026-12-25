"""Barrel trials from a run_barrel / run_approach log. Per trial and bot: the deck time (status samples, origin z >= 190 and y < 845: 60 Hz frames), landed / failed tries, link-closed lines.
usage: ctrials.py <host.log> [expected bots per trial]"""
import re, sys
from collections import defaultdict
log = sys.argv[1]
trial = None
pos = defaultdict(list)
ev = defaultdict(lambda: defaultdict(int))
closed = defaultdict(int)
nb = defaultdict(int)
for ln in open(log, encoding='latin1'):
    m = re.search(r'===TRIAL r=(\d+) nb=(\d+)', ln)
    if m:
        trial = int(m.group(1)); nb[trial] = int(m.group(2)); continue
    if trial is None:
        continue
    m = re.search(r'TFBOTZTEST status bot=(\d+) .* pos=(-?\d+),(-?\d+),(-?\d+) ', ln)
    if m:
        pos[(trial, int(m.group(1)))].append((int(m.group(2)), int(m.group(3)), int(m.group(4))))
        continue
    m = re.search(r'TFCLIMB try bot=(\d+) .* result=(\w+)', ln)
    if m:
        ev[(trial, int(m.group(1)))][m.group(2)] += 1
        ev[(trial, int(m.group(1)))]['try'] += 1
        continue
    m = re.search(r'TFCLIMB giveup bot=(\d+)', ln)
    if m:
        ev[(trial, int(m.group(1)))]['giveup'] += 1
    m = re.search(r'TFNAV (no-progress|stuck\w*) from=(\d+) to=(\d+).* blocked', ln)
    if m:
        closed[(trial, int(m.group(2)), int(m.group(3)))] += 1
    m = re.search(r'TFBOT (stuck|no-progress) slot=(\d+).*?(?:link[s]?[ =])(\d+) ?-> ?(\d+)', ln)
    if m and m.group(3) in ('481', '482', '483', '484'):
        ev[(trial, int(m.group(2)))][m.group(1)] += 1
tot = defaultdict(int)
times = []
print('trial bot deck-s  tries landed short wedge overrun giveup stuck no-progress')
for t in sorted(nb):
    reached = 0
    n = 0
    for (tt, b), p in sorted(pos.items()):
        if tt != t:
            continue
        if not any(abs(x[0] + 846) < 300 and 780 < x[1] < 1200 for x in p[:5]) and not p:
            continue
        n += 1
        deck = next((i for i, x in enumerate(p) if x[2] >= 190 and x[1] < 845), None)
        e = ev[(t, b)]
        if deck is not None:
            reached += 1
            times.append(deck * 7 / 60.0)
        print('%3d  %2d  %-6s %3d %3d %3d %3d %3d %3d %3d %3d' % (t, b, ('%.1f' % (deck * 7 / 60.0)) if deck is not None else '-', e['try'], e['landed'], e['short'], e['wedge'], e['overrun'], e['giveup'], e['stuck'], e['no-progress']))
    tot['trials'] += 1
    tot['bots'] += n
    tot['reached'] += reached
    tot['alltrials'] += 1 if reached == n and n > 0 else 0
print('bots on the deck: %d of %d; trials with every bot on the deck: %d of %d' % (tot['reached'], tot['bots'], tot['alltrials'], tot['trials']))
import statistics
closedTrials = sorted(set(t for (t, a, b) in closed if (a, b) == (481, 482)))
print('trials with the barrel link 481 -> 482 closed for the map: %d of %d %s' % (len(closedTrials), tot['trials'], closedTrials))
if times:
    print('deck time: median %.1f s, max %.1f s over %d bots' % (statistics.median(times), max(times), len(times)))
