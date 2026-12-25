import re, sys
# usage: python summarize_hg.py <host.log> : per round, at the countdown's end (END) and 16 s later (LATE): living human bots, holders / hunters,
# bots on the cs_italy_cz west balcony box (x -1130..-600, y 600..850, origin z > 150), the group lines (source high / others)
log = open(sys.argv[1], errors='replace').read().splitlines()
rounds = {}
cur = None
groups = []
for ln in log:
    m = re.match(r'^===(ROUND|END|LATE)-(\d+)', ln.strip())
    if m:
        kind, n = m.group(1), int(m.group(2))
        cur = (kind, n)
        if kind == 'ROUND':
            rounds[n] = {'groups': [], 'END': [], 'LATE': [], 'roles': [], 'hunt': 0}
        continue
    if cur is None:
        continue
    kind, n = cur
    r = rounds.get(n)
    if r is None:
        continue
    if 'TFBOTZ group id=' in ln and 'spot=-1' not in ln:
        r['groups'].append(ln)
    if 'TFBOTZ hunt-start' in ln:
        r['hunt'] += 1
    mm = re.search(r'TFBOTZTEST status bot=(\d+) group=(-?\d+) role=(\w+) trait=(\w+).* pos=(-?\d+),(-?\d+),(-?\d+)', ln)
    if mm and kind in ('END', 'LATE'):
        b, g, role, trait, x, y, z = mm.groups()
        r[kind].append((int(b), role, trait, int(x), int(y), int(z)))
tot = {'END': [0, 0, 0], 'LATE': [0, 0, 0]}
print("round | groups(high/other) | END: bots holders hunters on-balcony | LATE: bots holders hunters on-balcony")
for n in sorted(rounds):
    r = rounds[n]
    hi = sum(1 for g in r['groups'] if 'source=high' in g)
    ot = len(r['groups']) - hi
    out = []
    for k in ('END', 'LATE'):
        L = r[k]
        hold = sum(1 for t in L if t[1] == 'holder')
        hunt = sum(1 for t in L if t[1] == 'hunter')
        bal = sum(1 for t in L if -1130 <= t[3] <= -600 and 600 <= t[4] <= 850 and t[5] > 150)
        out.append("%d %d %d %d" % (len(L), hold, hunt, bal))
        tot[k][0] += len(L); tot[k][1] += hunt; tot[k][2] += bal
    print("%d | %d/%d | %s | %s" % (n, hi, ot, out[0], out[1]))
for k in ('END', 'LATE'):
    print("TOTAL %s: bots=%d hunters=%d on-balcony=%d" % (k, tot[k][0], tot[k][1], tot[k][2]))
