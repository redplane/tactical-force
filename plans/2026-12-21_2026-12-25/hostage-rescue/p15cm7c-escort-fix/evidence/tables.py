#!/usr/bin/env python3
# usage: python tables.py <runs dir>   (before/ and after/ hold <map>-<tag>.log, the engine.log of one natural run)
# prints the hostage tables (rescue wins, eliminations, time-outs, flank plans and pushes) and the bomb table (rounds with a planted bomb and their outcomes)
import re, sys, os, collections
BUILDS = tuple(os.environ.get('TF_BUILDS', 'before,after1,after2,after3,after').split(','))


def parse(path):
    rounds = []
    cur = 99
    c = collections.Counter()
    plans = collections.Counter()
    pushes = collections.Counter()
    bomb = []
    want = 'hostage-rescue' if os.path.basename(path).startswith('cs_') or '-cs_' in os.path.basename(path) else 'bomb-defuse'
    curmap = want		# the mode of the map being played: a run counts every round of its mode (a match ends after 5 round wins, the vote then picks the next map)
    with open(path, 'rb') as f:
        for raw in f:
            l = raw.decode('latin-1')
            m = re.search(r'TFGAMERULES rules=\S+ deathmatch=\d mode=(\S+) source=\S+ map=(\S+)', l)
            if m:
                curmap = m.group(1)
                continue
            if want and curmap != want:
                continue		# another mode (the vote picked a map of another kind)
            m = re.search(r'TFROUND start round=\d+ players=(\d+)', l)
            if m:
                cur = int(m.group(1))
                continue
            m = re.search(r'TFROUND end winner=(\w+) why=([\w-]+) round=(\d+) score=\S+ t=([\d.]+)', l)
            if m:
                rounds.append((m.group(1), m.group(2), float(m.group(4)), cur, int(m.group(3))))
                continue
            if 'TFBOTH rescued' in l:
                c['rescued'] += 1
            if 'TFBOTH cover ' in l:
                c['cover'] += 1
            m = re.search(r'TFBOTFLANK plan objective=(\w+) kind=(\w+)', l)
            if m:
                plans[m.group(1) + ':' + m.group(2)] += 1
            m = re.search(r'TFBOTFLANK push why=([\w-]+)', l)
            if m:
                pushes[m.group(1)] += 1
            if 'TFBOTFLANK skip' in l:
                c['skip'] += 1
            if 'TFBOTFLANK hop-skip' in l:
                c['hopskip'] += 1
            m = re.search(r'TFBOT exp-update map=\S+ round=(\d+) winner=(\w+) reason=([\w-]+) target=\S+ events=(\S*)', l)
            if m:
                ev = m.group(4)
                bomb.append((int(m.group(1)), m.group(2), m.group(3), 'plant@' in ev, 'defuse@' in ev, 'explode@' in ev))
    v = [r for r in rounds if r[3] >= 10]
    return v, c, plans, pushes, bomb


def hostage_row(path):
    v, c, plans, pushes, bomb = parse(path)
    n = len(v)
    resc = sum(1 for r in v if r[1] == 'hostages-rescued')
    sfwin = sum(1 for r in v if r[1] == 'rebels-eliminated')
    rebelwin = sum(1 for r in v if r[1] == 'sf-eliminated')
    tout = sum(1 for r in v if r[1] == 'hostages-not-rescued')
    other = n - resc - sfwin - rebelwin - tout
    avg = sum(r[2] for r in v) / n if n else 0
    return n, resc, sfwin, rebelwin, tout, other, avg, c, plans, pushes


def main():
    d = sys.argv[1]
    print('## Hostage rescue, natural play (5 v 5 bots)')
    print('| Map | Clock | Build | Valid rounds | **Rescue wins** | SF win by elimination | Rebel win by elimination | Time-out (Rebel) | Other | Avg round s | Hostages rescued by bots | Cover lines | Plans | Pushes |')
    print('|---|---|---|---|---|---|---|---|---|---|---|---|---|---|')
    for m in ('cs_office', 'cs_italy'):
        for t, tn in (('5', '5:00'), ('3', '3:00'), ('2.5', '2:30')):
            for b in BUILDS:
                p = os.path.join(d, b, '%s-%s.log' % (m, t))
                if not os.path.exists(p):
                    continue
                n, resc, sfw, rbw, tout, other, avg, c, plans, pushes = hostage_row(p)
                print('| %s | %s | %s | %d | **%d** | %d | %d | %d | %d | %.0f | %d | %d | %s | %s |' % (m, tn, b, n, resc, sfw, rbw, tout, other, avg, c['rescued'], c['cover'],
                      ', '.join('%s x%d' % kv for kv in sorted(plans.items())) or '-', ', '.join('%s x%d' % kv for kv in sorted(pushes.items())) or '-'))
    print()
    print('## Bomb defuse (de_), natural play (5 v 5 bots)')
    print('| Map | Build | Valid rounds | Rounds with a planted bomb | Defused | Exploded | Other end of a planted round | SF win (elimination) | Rebel win (elimination) | Time-up | Plans | Pushes |')
    print('|---|---|---|---|---|---|---|---|---|---|---|---|')
    for m in sorted({f.rsplit('.', 1)[0] for dd in BUILDS for f in (os.listdir(os.path.join(d, dd)) if os.path.isdir(os.path.join(d, dd)) else []) if f.startswith('de_')}):
        for b in BUILDS:
            p = os.path.join(d, b, m + '.log')
            if not os.path.exists(p):
                continue
            v, c, plans, pushes, bomb = parse(p)
            valid = {r[4] for r in v}
            br = [x for x in bomb if x[0] in valid]
            planted = [x for x in br if x[3]]
            defused = sum(1 for x in planted if x[2] == 'bomb-defused')
            exploded = sum(1 for x in planted if x[2] == 'target-bombed')
            oth = len(planted) - defused - exploded
            sfe = sum(1 for r in v if r[1] == 'sf')
            reb = sum(1 for r in v if r[1] == 'rebel' and r[1] != 'sf')
            tu = sum(1 for r in v if r[1] == 'time-up' or r[1] == 'target-saved')
            print('| %s | %s | %d | %d | %d | %d | %d | %d | %d | %d | %s | %s |' % (m, b, len(v), len(planted), defused, exploded, oth,
                  sum(1 for x in br if x[1] == 'sf' and x[2] == 'rebels-eliminated'), sum(1 for x in br if x[1] == 'rebel' and x[2] == 'sf-eliminated'), tu,
                  ', '.join('%s x%d' % kv for kv in sorted(plans.items())) or '-', ', '.join('%s x%d' % kv for kv in sorted(pushes.items())) or '-'))


main()
