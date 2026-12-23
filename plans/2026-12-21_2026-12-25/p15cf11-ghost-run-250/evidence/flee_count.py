# P15cf.11 evidence: the flee counts of one Ghost match log, the same definitions for every log (run-b-match.log of P15cf.10 and the P15cf.11 match).
# usage: python -I flee_count.py <log> [<log>...]
import re, sys
def count(path):
    c = dict(flees=0, nospot=0, arrived=0, unreachable=0, resumes=0, died_fleeing=0, died_hiding=0, unresolved=0, stuck=0, rounds=0, run_flee_moves=0)
    open_ = {}          # slot -> True while a flee has neither arrived nor been dropped
    def close_round():
        for s, v in list(open_.items()):
            if v: c['unresolved'] += 1
        open_.clear()
    for l in open(path, errors='replace'):
        if not l.startswith('TF'):
            continue
        m = re.match(r'TFBOT ghost-flee slot=(\d+) health=\S+ seen=\d+ aware=\d+ spot=(-?\d+)', l)
        if m:
            s = m.group(1)
            if int(m.group(2)) >= 0:
                if open_.get(s): c['unresolved'] += 1      # a new flee while the last one never ended (it died or the round restarted)
                c['flees'] += 1; open_[s] = True
            else:
                c['nospot'] += 1
            continue
        m = re.match(r'TFBOT ghost-flee slot=(\d+) arrived', l)
        if m: c['arrived'] += 1; open_[m.group(1)] = False; continue
        m = re.match(r'TFBOT ghost-flee slot=(\d+) spot=\d+ unreachable', l)
        if m: c['unreachable'] += 1; open_[m.group(1)] = False; continue
        m = re.match(r'TFBOT ghost-resume slot=(\d+)', l)
        if m: c['resumes'] += 1; open_[m.group(1)] = False; continue
        m = re.match(r'TFBOT ghost-flee slot=(\d+) died state=(\w+)', l)
        if m:
            c['died_' + m.group(2)] += 1
            continue
        if l.startswith('TFROUND start'):
            c['rounds'] += 1; close_round(); continue
        if l.startswith('TFBOT stuck'): c['stuck'] += 1; continue
        if 'ghost-move' in l and 'why=flee' in l: c['run_flee_moves'] += 1
    close_round()
    return c
for p in sys.argv[1:]:
    c = count(p)
    reach = c['arrived']
    print(p); print('  ', c)
    if c['flees']:
        print('   flees=%d arrived=%d (%.0f %% of flees) resumes=%d (%.0f %%) unreachable=%d unresolved(died or round ended before arriving)=%d' % (c['flees'], reach, 100.0*reach/c['flees'], c['resumes'], 100.0*c['resumes']/c['flees'], c['unreachable'], c['unresolved']))
