#!/usr/bin/env python3
# usage: python tables.py <runs dir> : the before / fix-cap-2 / fix-cap-4 tables (base/, after/, cap4/ hold <map>-<roundtime>.log)
import re, sys, os, collections

def stats(path):
    rounds = []
    cur = 99
    c = collections.Counter()
    kills = []
    with open(path, 'rb') as f:
        for raw in f:
            l = raw.decode('latin-1')
            m = re.search(r'TFROUND start round=\d+ players=(\d+)', l)
            if m:
                cur = int(m.group(1)); continue
            m = re.search(r'TFROUND end winner=(\w+) why=([\w-]+) round=\d+ score=\S+ t=([\d.]+)', l)
            if m:
                rounds.append((m.group(1), m.group(2), float(m.group(3)), cur)); continue
            if 'TFBOTH rescued' in l: c['rescued'] += 1
            m = re.search(r'TFHOSTAGE blocked .*action=(\w+)', l)
            if m: c['blocked-' + m.group(1)] += 1
            for k in ('yield ', 'yield-asked', 'hop '):
                if 'TFHOSTAGE ' + k in l and (k != 'hop ' or ' leader=' in l): c[k.strip()] += 1
            if 'TFNAV pit' in l: c['pit'] += 1
            m = re.search(r'TFHOSTAGE killed ent=\d+ attacker=(\d+) team=(\w+)', l)
            if m: kills.append(m.group(2))
    v = [r for r in rounds if r[3] >= 10]
    return v, c, kills

def row(d, name):
    p = os.path.join(sys.argv[1], d, name + '.log')
    if not os.path.exists(p):
        return None
    v, c, kills = stats(p)
    n = len(v)
    resc = sum(1 for r in v if r[1] == 'hostages-rescued')
    elim = sum(1 for r in v if r[1].endswith('eliminated'))
    tout = sum(1 for r in v if r[1] == 'hostages-not-rescued')
    return n, resc, elim, tout, c['rescued'], len(kills), kills.count('rebel'), c

maps = ['cs_office', 'cs_italy']
times = [('2.5', '150 s'), ('3', '3 min'), ('5', '5 min')]
cols = [('base', 'before'), ('after', 'fix, cap 2'), ('cap4', 'fix, cap 4'), ('cap4s', 'fix, cap 4 + stuck fix')]
print('| Map | Round time | Build | Valid rounds | Rescue wins | Elimination | Time-out (Rebel) | Hostages rescued by bots | Hostages killed (by Rebel) | yields / hops / pits | blocked waits |')
print('|---|---|---|---|---|---|---|---|---|---|---|')
for m in maps:
    for t, tn in times:
        for d, dn in cols:
            r = row(d, '%s-%s' % (m, t))
            if not r:
                print('| %s | %s | %s | (not run) | | | | | | | |' % (m, tn, dn)); continue
            n, resc, elim, tout, br, k, kr, c = r
            print('| %s | %s | %s | %d | %d | %d | %d | %d | %d (%d) | %d / %d / %d | %d |' % (m, tn, dn, n, resc, elim, tout, br, k, kr, c['yield'] + c['yield-asked'], c['hop'], c['pit'], c['blocked-wait']))
