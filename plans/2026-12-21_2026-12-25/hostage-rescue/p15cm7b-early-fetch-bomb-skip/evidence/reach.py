#!/usr/bin/env python3
# usage: python reach.py <runs dir>
# How far does the Special Force team get in a counted hostage round (started with >= 10 players)? Per map and build:
# rounds where a Special Force bot made a hostage follow (a call, result=follow), rounds where a bot led (TFBOTH lead), rounds where a hostage was rescued,
# and the average number of Special Force bots alive when the first call happened is not known from the log, so the round's length and its end reason are listed instead.
import os, re, sys, glob, collections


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
                cur = {'players': int(m.group(2)), 'follow': 0, 'lead': 0, 'rescued': 0, 'refuse': 0}
                continue
            if cur is None:
                continue
            if 'TFHOSTAGE call ' in l and 'team=sf' in l and 'result=follow' in l:
                cur['follow'] += 1
            if 'TFBOTH lead slot' in l:
                cur['lead'] += 1
            if 'TFHOSTAGE rescued' in l or 'TFBOTH rescued' in l:
                cur['rescued'] += 1
            m = re.search(r'TFROUND end winner=(\w+) why=([\w-]+) round=\d+ score=\S+ t=([\d.]+)', l)
            if m:
                cur['why'] = m.group(2)
                cur['t'] = float(m.group(3))
                if cur['players'] >= 10:
                    out.append(cur)
                cur = None
    return out


def main():
    d = sys.argv[1]
    print('| Map | Build | Counted rounds | Rounds where an SF bot made a hostage follow | Rounds where an SF bot led hostages out | Rounds with a hostage rescued |')
    print('|---|---|---|---|---|---|')
    for m in ('cs_office', 'cs_italy'):
        for b in ('before', 'm1', 'h46', 'after'):
            rs = []
            for p in sorted(glob.glob(os.path.join(d, b, m + '-5-*.log'))):
                rs += rounds_of(p)
            if not rs:
                continue
            print('| %s | %s | %d | %d | %d | %d |' % (m, b, len(rs), sum(1 for r in rs if r['follow']), sum(1 for r in rs if r['lead']), sum(1 for r in rs if r['rescued'])))


main()
