import re, sys, statistics, collections
# usage: an.py <log> [label]
log = open(sys.argv[1], errors='replace').read().split('\n')
trials = []   # (spot, reached, t, counters)
cur = None
keys = {
 'giveup': r'TFCLIMB giveup', 'fell': r'TFCLIMB fell', 'stuck': r'TFBOT stuck slot=\d+ link .*re-planning',
 'noprog': r'TFBOT no-progress', 'tryfail': r'TFCLIMB try .*result=(?!landed)', 'underfire': r'TFCLIMB try .*under-fire=1',
 'retry': r'TFCLIMB retry', 'shove': r'TFZOMBIE shove ', 'shoveskip': r'TFZOMBIE shove-skip', 'closed': r'closed|TFCLIMB close',
}
for ln in log:
    m = re.match(r'TFZREACH start spot=(\d+) pos=\(([-\d]+ [-\d]+ [-\d]+)\)', ln)
    if m:
        cur = {'spot': m.group(2), 'c': collections.Counter()}
        continue
    m = re.match(r'TFZREACH spot=(\d+) .*reached=(\d) t=([\d.]+)', ln)
    if m and cur is not None:
        trials.append((cur['spot'], int(m.group(2)), float(m.group(3)), cur['c']))
        cur = None
        continue
    if cur is not None:
        for k, p in keys.items():
            if re.search(p, ln): cur['c'][k] += 1
by = collections.defaultdict(list)
for s, r, t, c in trials: by[s].append((r, t, c))
tot = collections.Counter(); allr = []; n = 0; reached = 0
print('label', sys.argv[2] if len(sys.argv) > 2 else '')
for s in sorted(by):
    L = by[s]; rt = [t for r, t, c in L if r]
    print('spot %s: reached %d of %d  median(reached)=%.1f  mean=%.1f  unreached-as-60=%s' % (s, len(rt), len(L), statistics.median(rt) if rt else -1, statistics.mean(rt) if rt else -1, '%.1f' % statistics.median([t if r else 60.0 for r, t, c in L])))
    for r, t, c in L:
        tot.update(c)
    allr += [t for r, t, c in L if r]; n += len(L); reached += len(rt)
print('ALL: reached %d of %d  median=%.1f  median(unreached=60)=%.1f' % (reached, n, statistics.median(allr) if allr else -1, statistics.median([t if r else 60.0 for s in by for r, t, c in by[s]])))
print('counters (per', n, 'trials):', dict(tot))
