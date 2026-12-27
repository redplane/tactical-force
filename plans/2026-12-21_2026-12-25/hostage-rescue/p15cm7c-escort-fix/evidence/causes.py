#!/usr/bin/env python3
# usage: python causes.py <log> [<log> ...]
# Per counted hostage round (started with >= 10 players): escorts (TFBOTH lead), path lengths, no-route waits (TFHOSTAGE wait why=no-route), lead-back (turn-backs), rescues, unfollows, how the round ended.
import re, sys, collections


def rounds_of(path):
    out = []
    cur = None
    mode = 'hostage-rescue'
    with open(path, 'rb') as f:
        for raw in f:
            l = raw.decode('latin-1')
            m = re.search(r'TFGAMERULES rules=\S+ deathmatch=\d mode=(\S+) source=\S+ map=(\S+)', l)
            if m:
                mode = m.group(1)
                continue
            if mode != 'hostage-rescue':
                continue
            m = re.search(r'TFROUND start round=(\d+) players=(\d+)', l)
            if m:
                cur = dict(players=int(m.group(2)), leads=[], noroute=0, noroute_ents=set(), back=0, rescued=0, follow=0, unfollow=0, why='?', t=0)
                continue
            if cur is None:
                continue
            m = re.search(r'TFBOTH lead slot=\d+ zone=\d+ by=(\S+) path=(-?\d+)', l)
            if m:
                cur['leads'].append((m.group(1), int(m.group(2))))
            if 'TFHOSTAGE wait' in l and 'why=no-route' in l:
                cur['noroute'] += 1
                m = re.search(r'ent=(\d+)', l)
                cur['noroute_ents'].add(m.group(1))
            if 'TFBOTH lead-back slot' in l:
                cur['back'] += 1
            if 'TFBOTH rescued' in l:
                cur['rescued'] += 1
            if 'TFHOSTAGE call ' in l and 'team=sf' in l and 'result=follow' in l:
                cur['follow'] += 1
            if 'TFHOSTAGE unfollow' in l:
                cur['unfollow'] += 1
            m = re.search(r'TFROUND end winner=(\w+) why=([\w-]+) round=\d+ score=\S+ t=([\d.]+)', l)
            if m:
                cur['why'] = m.group(2)
                cur['t'] = float(m.group(3))
                if cur['players'] >= 10:
                    out.append(cur)
                cur = None
    return out


def main():
    rs = []
    for p in sys.argv[1:]:
        rs += rounds_of(p)
    n = len(rs)
    print('counted rounds', n)
    led = [r for r in rs if r['leads']]
    print('rounds with an escort (lead line):', len(led))
    paths = [p for r in rs for (b, p) in r['leads'] if b in ('path', 'route')]
    print('lead lines by path:', len(paths), ' >=8000 u:', sum(1 for p in paths if p >= 8000), ' >=5000:', sum(1 for p in paths if p >= 5000), ' median', sorted(paths)[len(paths) // 2] if paths else None)
    print('lead lines straight-no-route:', sum(1 for r in rs for (b, p) in r['leads'] if b not in ('path', 'route')))
    print('rounds where the first escort path >= 8000:', sum(1 for r in led if r['leads'][0][0] in ('path', 'route') and r['leads'][0][1] >= 8000))
    print('rounds with a no-route wait:', sum(1 for r in rs if r['noroute']), ' events total', sum(r['noroute'] for r in rs), ' distinct hostages stuck (round-ent)', sum(len(r['noroute_ents']) for r in rs))
    print('rounds with lead-back:', sum(1 for r in rs if r['back']), ' lines total', sum(r['back'] for r in rs))
    print('rounds with follow:', sum(1 for r in rs if r['follow']), ' with rescue:', sum(1 for r in rs if r['rescued']), ' rescued hostages', sum(r['rescued'] for r in rs))
    print('rounds with unfollow:', sum(1 for r in rs if r['unfollow']))
    print('end:', dict(collections.Counter(r['why'] for r in rs)))
    print('escort rounds: with no-route', sum(1 for r in led if r['noroute']), ' with lead-back', sum(1 for r in led if r['back']), ' with path>=8000', sum(1 for r in led if any(b in ('path', 'route') and p >= 8000 for b, p in r['leads'])),
          ' with none of the three', sum(1 for r in led if not r['noroute'] and not r['back'] and not any(b in ('path', 'route') and p >= 8000 for b, p in r['leads'])))


main()
