#!/usr/bin/env python3
# usage: python tables7d.py <runs dir>   (<runs>/<build>/<map>-5-<a|b>.log: the engine.log of one natural run each)
# Per map and build, over the counted rounds (started with >= 10 players, hostage rescue mode): rescue wins, wins by elimination, clock run-outs, hostages rescued by bots,
# no-route waits (TFHOSTAGE wait why=no-route), turn-backs (TFBOTH lead-back lines: a line is logged at most every 3 s while a leader walks back, trips = lines with trip=N when present),
# escorts (TFBOTH lead lines) and escort path costs >= 8000.
import os, re, sys, glob, collections


def rounds_of(path, want):
    out = []
    cur = None
    mode = 'hostage-rescue'
    mapname = want
    with open(path, 'rb') as f:
        for raw in f:
            l = raw.decode('latin-1')
            m = re.search(r'TFGAMERULES rules=\S+ deathmatch=\d mode=(\S+) source=\S+ map=(\S+)', l)
            if m:
                mode = m.group(1)
                mapname = m.group(2)
                continue
            if mode != 'hostage-rescue' or mapname != want:
                continue
            m = re.search(r'TFROUND start round=(\d+) players=(\d+)', l)
            if m:
                cur = collections.Counter(players=int(m.group(2)))
                continue
            if cur is None:
                continue
            m = re.search(r'TFBOTH lead slot=\d+ zone=\d+ by=(\S+) path=(-?\d+)', l)
            if m:
                cur['escorts'] += 1
                if m.group(1) in ('path', 'route', 'approach') and int(m.group(2)) >= 8000:
                    cur['long'] += 1
            if 'TFHOSTAGE wait' in l and 'why=no-route' in l:
                cur['noroute'] += 1
            m = re.search(r'TFBOTH lead-back slot=\d+ lag=\d+ followers=\d+( why=\S+ trip=(\d+))?', l)
            if m:
                cur['backlines'] += 1
                if m.group(2):
                    cur['trips'] += 1
            if 'TFBOTH rescued' in l:
                cur['rescued'] += 1
            if 'TFHOSTAGE turn wait' in l:
                cur['turnwait'] += 1
            if 'TFBOTH lead-approach slot' in l:
                cur['approach'] += 1
            m = re.search(r'TFROUND end winner=(\w+) why=([\w-]+) round=\d+ score=\S+ t=([\d.]+)', l)
            if m:
                cur['why_' + m.group(2)] = 1
                cur['t'] = float(m.group(3))
                if cur['players'] >= 10:
                    out.append(cur)
                cur = None
    return out


def main():
    d = sys.argv[1]
    builds = sys.argv[2].split(',') if len(sys.argv) > 2 else ['before', 'after']
    maps = sys.argv[3].split(',') if len(sys.argv) > 3 else ['cs_italy', 'cs_office', 'cs_747']
    print('| Map | Build | Runs | Completed rounds | **Rescue wins** | SF win by elimination | Rebel win by elimination | Clock run-out | Hostages rescued by bots | Rounds with a rescue | No-route waits | Turn-back lines | Turn-back trips | Escorts (lead lines) | Escorts of cost >= 8000 | Turn waits (crowd rule) | Approach nodes reached | Avg round s |')
    print('|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|')
    for m in maps:
        for b in builds:
            files = sorted(glob.glob(os.path.join(d, b, m + '-5-*.log')))
            if not files:
                continue
            rs = []
            for p in files:
                rs += rounds_of(p, m)
            n = len(rs)
            s = lambda k: sum(r[k] for r in rs)
            print('| %s | %s | %d | %d | **%d** | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d | %.0f |' % (m, b, len(files), n, s('why_hostages-rescued'), s('why_rebels-eliminated'), s('why_sf-eliminated'), s('why_hostages-not-rescued'),
                  s('rescued'), sum(1 for r in rs if r['rescued']), s('noroute'), s('backlines'), s('trips'), s('escorts'), s('long'), s('turnwait'), s('approach'), (sum(r['t'] for r in rs) / n) if n else 0))


main()
