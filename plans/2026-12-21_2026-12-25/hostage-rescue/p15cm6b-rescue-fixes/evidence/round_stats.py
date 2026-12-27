#!/usr/bin/env python3
# usage: python round_stats.py <engine log> [...]  : the round outcomes and the TFBOTH counts of a hostage rescue bot run
import re, sys, collections

for path in sys.argv[1:]:
    rounds = []
    curplayers = 99
    counts = collections.Counter()
    hurt = collections.Counter()
    kills = []
    rescue_slots = collections.Counter()
    with open(path, 'rb') as f:
        for raw in f:
            line = raw.decode('latin-1')
            m = re.search(r'TFROUND start round=(\d+) players=(\d+)', line)
            if m:
                curplayers = int(m.group(2))
                continue
            m = re.search(r'TFHOSTAGE blocked .*action=(\w+)', line)
            if m:
                counts['blocked-' + m.group(1)] += 1
            m = re.search(r'TFHOSTAGE (wait|yield|unstick|nudge|hop|rescued) ', line)
            if m:
                counts['hostage-' + m.group(1)] += 1
            m = re.search(r'TFROUND end winner=(\w+) why=([\w-]+) round=(\d+) score=(\S+) t=([\d.]+)', line)
            if m:
                rounds.append(m.groups() + (curplayers,))
                continue
            m = re.search(r'TFBOTH (call|rescued|refused|unreachable|lead|holdfire|holdfrag|guard|hostage-hurt|lead-back|lead-wait|task) ', line)
            if m:
                k = m.group(1)
                if k == 'task':
                    t = re.search(r'task=(\w+)', line)
                    k = 'task-' + t.group(1)
                counts[k] += 1
                if k == 'call':
                    counts['call-' + re.search(r'result=([\w-]+)', line).group(1)] += 1
                if k == 'rescued':
                    rescue_slots[re.search(r'slot=(\d+)', line).group(1)] += 1
                if k == 'hostage-hurt':
                    mm = re.search(r'attacker=(\d+) kind=(\w+) .*inflictor=(\w+)', line)
                    hurt[(mm.group(2), mm.group(3))] += 1
            m = re.search(r'TFHOSTAGE killed ent=(\d+) attacker=(\d+) team=(\w+)', line)
            if m:
                kills.append(m.groups())
    allrounds = len(rounds)
    rounds = [r for r in rounds if r[5] >= 10]
    print('== %s (rounds that started with fewer than 10 players (the warm-up) skipped: %d of %d rounds counted)' % (path, len(rounds), allrounds))
    print('rounds: %d' % len(rounds))
    by = collections.Counter((r[0], r[1]) for r in rounds)
    for (w, why), n in sorted(by.items()):
        print('  %-6s %-22s %d' % (w, why, n))
    rescue_wins = sum(1 for r in rounds if r[1] == 'hostages-rescued')
    elim = sum(1 for r in rounds if r[1].endswith('eliminated'))
    tout = sum(1 for r in rounds if r[1] == 'hostages-not-rescued')
    print('  wins by rescue=%d, by elimination=%d, by time-out (Rebels)=%d, other=%d' % (rescue_wins, elim, tout, len(rounds) - rescue_wins - elim - tout))
    for r in rounds:
        print('   round %s: %s by %s (%ss) score %s' % (r[2], r[0], r[1], r[4], r[3]))
    print('counts: ' + ', '.join('%s=%d' % (k, v) for k, v in sorted(counts.items())))
    print('hostages killed: %d %s' % (len(kills), kills))
    print('hostage damage by bots (kind, inflictor): %s' % dict(hurt))
    print('bot rescues by slot: %s' % dict(rescue_slots))
