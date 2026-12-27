#!/usr/bin/env python3
# usage: python tables7b.py <runs dir>   (<runs>/before and <runs>/after hold <map>-5-<a|b>.log (hostage) and de_*-<a|b>.log (bomb): the engine.log of one natural run each)
# Sums the runs of one map and build: completed rounds (started with >= 10 players), rescue wins, eliminations, clock run-outs, hostages rescued, early-fetch / plan / push lines.
import os, sys, re, glob, collections
here = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(here, 'tables.py')).read().replace('\nmain()\n', '\n')
ns = {}
exec(compile(src, 'tables.py', 'exec'), ns)
parse = ns['parse']


def count(path, pat):
    n = collections.Counter()
    with open(path, 'rb') as f:
        for raw in f:
            l = raw.decode('latin-1')
            m = re.search(pat, l)
            if m:
                n[m.group(1) if m.groups() else 'x'] += 1
    return n


def main():
    d = sys.argv[1]
    print('## Hostage rescue, natural play (5 v 5 bots, 5:00 clock)')
    print('| Map | Build | Runs | Completed rounds | **Rescue wins** | SF win by elimination | Rebel win by elimination | Clock run-out (Rebel) | Other | Avg round s | Hostages rescued by bots | Plans | Pushes | Early fetch |')
    print('|---|---|---|---|---|---|---|---|---|---|---|---|---|---|')
    for m in ('cs_office', 'cs_italy'):
        for b in ('before', 'm1', 'h46', 'after'):
            files = sorted(glob.glob(os.path.join(d, b, m + '-5-*.log')))
            if not files:
                continue
            n = resc = sfw = rbw = tout = resc_bots = 0
            tot = 0.0
            plans = collections.Counter(); pushes = collections.Counter(); early = collections.Counter()
            for p in files:
                v, c, pl, pu, bomb = parse(p)
                n += len(v)
                resc += sum(1 for r in v if r[1] == 'hostages-rescued')
                sfw += sum(1 for r in v if r[1] == 'rebels-eliminated')
                rbw += sum(1 for r in v if r[1] == 'sf-eliminated')
                tout += sum(1 for r in v if r[1] == 'hostages-not-rescued')
                tot += sum(r[2] for r in v)
                resc_bots += c['rescued']
                plans.update(pl); pushes.update(pu)
                early.update(count(p, r'TFBOTFLANK early-fetch (start|held|end why=\w+)'))
            oth = n - resc - sfw - rbw - tout
            print('| %s | %s | %d | %d | **%d** | %d | %d | %d | %d | %.0f | %d | %s | %s | %s |' % (m, b, len(files), n, resc, sfw, rbw, tout, oth, tot / n if n else 0, resc_bots,
                  ', '.join('%s x%d' % kv for kv in sorted(plans.items())) or '-', ', '.join('%s x%d' % kv for kv in sorted(pushes.items())) or '-', ', '.join('%s x%d' % kv for kv in sorted(early.items())) or '-'))
    print()
    print('## Bomb defuse (retaking a planted bomb), natural play')
    print('| Map | Build | Runs | Completed rounds | Rounds with a planted bomb | Defused | Exploded | Other end of a planted round | Plans | Pushes | Skips |')
    print('|---|---|---|---|---|---|---|---|---|---|---|')
    tot = {}
    for m in sorted({os.path.basename(f).rsplit('-', 1)[0] for f in glob.glob(os.path.join(d, '*', 'de_*.log'))}):
        for b in ('before', 'm1', 'h46', 'after'):
            files = sorted(glob.glob(os.path.join(d, b, m + '-*.log')))
            if not files:
                continue
            n = pl_n = de = ex = 0
            plans = collections.Counter(); pushes = collections.Counter(); skips = collections.Counter()
            for p in files:
                v, c, pl, pu, bomb = parse(p)
                valid = {r[4] for r in v}
                br = [x for x in bomb if x[0] in valid]
                planted = [x for x in br if x[3]]
                n += len(v); pl_n += len(planted)
                de += sum(1 for x in planted if x[2] == 'bomb-defused')
                ex += sum(1 for x in planted if x[2] == 'target-bombed')
                plans.update(pl); pushes.update(pu)
                skips.update(count(p, r'TFBOTFLANK skip objective=bomb why=([\w-]+)'))
            t = tot.setdefault(b, [0, 0, 0, 0, 0])
            t[0] += len(files); t[1] += n; t[2] += pl_n; t[3] += de; t[4] += ex
            print('| %s | %s | %d | %d | %d | %d | %d | %d | %s | %s | %s |' % (m, b, len(files), n, pl_n, de, ex, pl_n - de - ex,
                  ', '.join('%s x%d' % kv for kv in sorted(plans.items())) or '-', ', '.join('%s x%d' % kv for kv in sorted(pushes.items())) or '-', ', '.join('%s x%d' % kv for kv in sorted(skips.items())) or '-'))
    for b, t in tot.items():
        print('| **all de_** | %s | %d | %d | %d | **%d** | %d | %d | | | |' % (b, t[0], t[1], t[2], t[3], t[4], t[2] - t[3] - t[4]))


main()
