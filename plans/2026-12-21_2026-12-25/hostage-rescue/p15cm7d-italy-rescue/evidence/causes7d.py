#!/usr/bin/env python3
# usage: python causes7d.py <runs dir> <builds, comma> <maps, comma>
# What stopped the hostages, per map and build, over the whole log of each run (hostage rounds only): the no-route waits and how many of them had no waypoint reachable at all from the hostage ("from=-1"),
# the links the hostages themselves reported stuck (TFNAV stuck with the hostage ability set walk|run|crouch|jump|drop) and the most frequent ones, the crowd rule (turn wait / turn go),
# the escorts by kind (by=approach / route / path) and the leaders that stood on an approach node.
import os, re, sys, glob, collections


def main():
    d = sys.argv[1]
    builds = sys.argv[2].split(',')
    maps = sys.argv[3].split(',')
    for m in maps:
        for b in builds:
            files = sorted(glob.glob(os.path.join(d, b, m + '-5-*.log')))
            if not files:
                continue
            c = collections.Counter()
            links = collections.Counter()
            for p in files:
                mode = 'hostage-rescue'
                mapname = m
                for raw in open(p, 'rb'):
                    l = raw.decode('latin-1')
                    mm = re.search(r'TFGAMERULES rules=\S+ deathmatch=\d mode=(\S+) source=\S+ map=(\S+)', l)
                    if mm:
                        mode = mm.group(1)
                        mapname = mm.group(2)
                        continue
                    if mode != 'hostage-rescue' or mapname != m:
                        continue
                    if 'TFHOSTAGE wait' in l and 'why=no-route' in l:
                        c['noroute'] += 1
                        if ' from=-1(' in l:
                            c['noroute_from_minus1'] += 1
                    mm = re.search(r'TFNAV stuck from=(\d+) to=(\d+) abilities=walk\|run\|crouch\|jump\|drop failures=(\d)', l)
                    if mm:
                        c['hostage_stuck_reports'] += 1
                        links['%s->%s' % (mm.group(1), mm.group(2))] += 1
                    if 'TFHOSTAGE turn wait' in l:
                        c['turn_wait'] += 1
                    if 'TFHOSTAGE turn go' in l:
                        c['turn_go'] += 1
                    mm = re.search(r'TFBOTH lead slot=\d+ zone=\d+ by=(\S+)', l)
                    if mm:
                        c['lead_' + mm.group(1)] += 1
                    if 'TFBOTH lead-approach slot' in l:
                        c['approach_reached'] += 1
                    if 'lead-approach-fail' in l:
                        c['approach_fail'] += 1
                    if 'TFBOTH rescued' in l:
                        c['rescued'] += 1
                    if 'TFHOSTAGE stranded hostage' in l:
                        c['stranded_relaxed'] += 1
            print('### %s %s (%d logs)' % (m, b, len(files)))
            print('  ' + ', '.join('%s=%d' % (k, v) for k, v in sorted(c.items())))
            print('  top hostage-stuck links: ' + ', '.join('%s x%d' % (k, v) for k, v in links.most_common(8)))


main()
