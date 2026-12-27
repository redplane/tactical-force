#!/usr/bin/env python3
# usage: python bomb_table.py <name>=<log> [<name>=<log> ...]   (several runs of one build are summed; rounds of another mode, after the vote picked a cs_ map, are not counted)
# For every bomb-defuse round that started with at least 10 players: was a bomb planted, did the round end by a defuse, an explosion, an elimination or the clock.
import re, sys, collections


def one(path):
    rows = []
    mode = 'bomb-defuse'
    players = 99
    pending = []
    plans = collections.Counter()
    pushes = collections.Counter()
    roundlist = []
    exp = {}
    with open(path, 'rb') as f:
        for raw in f:
            l = raw.decode('latin-1')
            m = re.search(r'TFGAMERULES rules=\S+ deathmatch=\d mode=(\S+) source=\S+ map=(\S+)', l)
            if m:
                mode = m.group(1)
                continue
            if mode != 'bomb-defuse':
                continue
            m = re.search(r'TFROUND start round=(\d+) players=(\d+)', l)
            if m:
                players = int(m.group(2))
                planted = False
                continue
            m = re.search(r'TFBOTFLANK plan objective=bomb kind=(\w+)', l)
            if m:
                plans[m.group(1)] += 1
            m = re.search(r'TFBOTFLANK push why=([\w-]+)', l)
            if m:
                pushes[m.group(1)] += 1
            m = re.search(r'TFBOT exp-update map=\S+ round=(\d+) winner=(\w+) reason=([\w-]+) target=\S+ events=(\S*)', l)
            if m:
                exp = {'planted': 'plant@' in m.group(4)}
            m = re.search(r'TFROUND end winner=(\w+) why=([\w-]+) round=(\d+)', l)
            if m:
                if players >= 10:
                    roundlist.append((m.group(1), m.group(2), exp.get('planted', False)))
                exp = {}
    return roundlist, plans, pushes


def main():
    groups = collections.OrderedDict()
    for a in sys.argv[1:]:
        n, p = a.split('=', 1)
        groups.setdefault(n, []).append(p)
    print('| Build | Runs | Valid rounds | Rounds with a planted bomb | Defused | Exploded | Other end of a planted round | Rounds without a plant: SF eliminated Rebels | Rebels eliminated SF | Clock | Flank plans | Pushes |')
    print('|---|---|---|---|---|---|---|---|---|---|---|---|')
    for n, paths in groups.items():
        rl = []
        plans = collections.Counter()
        pushes = collections.Counter()
        for p in paths:
            r, pl, pu = one(p)
            rl += r
            plans.update(pl)
            pushes.update(pu)
        planted = [r for r in rl if r[2]]
        defused = sum(1 for r in planted if r[1] == 'bomb-defused')
        exploded = sum(1 for r in planted if r[1] == 'target-bombed')
        other = len(planted) - defused - exploded
        np = [r for r in rl if not r[2]]
        print('| %s | %d | %d | %d | %d | %d | %d | %d | %d | %d | %s | %s |' % (n, len(paths), len(rl), len(planted), defused, exploded, other,
              sum(1 for r in np if r[1] == 'rebels-eliminated'), sum(1 for r in np if r[1] == 'sf-eliminated'), sum(1 for r in np if r[1] in ('target-saved', 'time-up')),
              ', '.join('%s x%d' % kv for kv in sorted(plans.items())) or '-', ', '.join('%s x%d' % kv for kv in sorted(pushes.items())) or '-'))


main()
