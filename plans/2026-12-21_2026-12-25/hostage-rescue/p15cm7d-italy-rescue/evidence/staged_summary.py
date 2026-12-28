#!/usr/bin/env python3
# usage: python staged_summary.py <engine.log> [...]
# For each staged run (evidence/st_staged.cfg: five Special Force bots, the host the only Rebel): the hostages rescued in round 1, how round 1 ended and when,
# the approach nodes reached, the crowd-rule waits, the hostage stuck reports and the number of "landed" lines per hostage entity (a hostage that lands again and again is looping).
import re, sys, collections

for p in sys.argv[1:]:
    rescued = 0
    end = ''
    approach = turns = stuck = 0
    landed = collections.Counter()
    for raw in open(p, 'rb'):
        l = raw.decode('latin-1')
        if 'TFROUND end' in l:
            m = re.search(r'why=(\S+).*t=(\S+)', l)
            end = '%s at %s s' % (m.group(1), m.group(2)) if m else l.strip()
            break
        m = re.search(r'TFBOTH rescued .* rescued=(\d+)', l)
        if m:
            rescued = max(rescued, int(m.group(1)))
        if 'TFBOTH lead-approach slot' in l:
            approach += 1
        if 'TFHOSTAGE turn wait' in l:
            turns += 1
        if re.search(r'TFNAV stuck .*abilities=walk\|run\|crouch\|jump\|drop ', l):
            stuck += 1
        m = re.search(r'TFNPC landed idx=(\d+)', l)
        if m:
            landed[m.group(1)] += 1
    print('%s: round 1: %d of 4 hostages rescued, ended %s; approach nodes reached %d, turn waits %d, hostage stuck reports %d, most landings of one hostage %d' % (
        p.replace('\\', '/').split('/')[-1], rescued, end, approach, turns, stuck, max(landed.values()) if landed else 0))
