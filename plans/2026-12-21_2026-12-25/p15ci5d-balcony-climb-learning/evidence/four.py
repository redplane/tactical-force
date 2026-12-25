"""Four-bot trials (run_approach.sh): per trial, the bots on the deck at the end (RESULT status: origin z >= 190 and y < 845 is the deck), the arrive lines,
and the seconds after SAMPLE-BEGIN (frames / 60, from the status samples) at which link 481 -> 482 and 261 -> 481 were closed map-wide ("blocked")."""
import re, sys
from collections import defaultdict
log = sys.argv[1]
trials = []
cur = None
phase = None
frame = 0
for ln in open(log, encoding='latin1'):
    m = re.search(r'===TRIAL r=(\d+)', ln)
    if m:
        cur = dict(r=int(m.group(1)), arrive=[], blocked=[], result={}, reports=defaultdict(int))
        trials.append(cur)
        phase = 'pre'
        frame = 0
        continue
    if cur is None:
        continue
    if '===SAMPLE-BEGIN' in ln:
        phase = 'sample'
        continue
    if '===SAMPLE-END' in ln:
        phase = 'post'
        continue
    if '===RESULT' in ln:
        phase = 'result'
        continue
    if phase == 'sample' and 'TFBOTZTEST status bot=2 ' in ln:
        frame += 1
    m = re.search(r'TFBOTZTEST status bot=(\d+) .* pos=(-?\d+),(-?\d+),(-?\d+)', ln)
    if m and phase == 'result':
        cur['result'][int(m.group(1))] = (int(m.group(2)), int(m.group(3)), int(m.group(4)))
    m = re.search(r'TFBOTZ arrive bot=(\d+) .*node=(\d+)', ln)
    if m:
        cur['arrive'].append((int(m.group(1)), int(m.group(2)), round(frame / 60.0, 1)))
    m = re.search(r'TFNAV (no-progress|stuck) from=(\d+) to=(\d+).*?(blocked)?\s*$', ln.strip())
    if m:
        cur['reports'][(m.group(2), m.group(3))] += 1
        if m.group(4) and not any(b[0] == '%s->%s' % (m.group(2), m.group(3)) for b in cur['blocked']):
            cur['blocked'].append(('%s->%s' % (m.group(2), m.group(3)), m.group(1), round(frame / 60.0, 1)))
tot = defaultdict(int)
for t in trials:
    deck = sorted(b for b, p in t['result'].items() if p[2] >= 190 and p[1] < 845)
    tot['bots'] += len(t['result'])
    tot['deck'] += len(deck)
    tot['all4'] += 1 if len(deck) == 4 else 0
    tot['closed-481-482'] += 1 if any(b[0] == '481->482' for b in t['blocked']) else 0
    tot['trials'] += 1
    print('trial %d: on the deck at the end %d of %d %s; arrive %s; closed for the map %s; reports %s' % (t['r'], len(deck), len(t['result']), deck, t['arrive'], t['blocked'],
          dict(('%s->%s' % k, v) for k, v in t['reports'].items())))
print(dict(tot))
