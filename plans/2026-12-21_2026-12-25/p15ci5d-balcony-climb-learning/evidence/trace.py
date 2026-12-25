"""Compact trace of one bot in one trial after its link 481 -> 482 starts: every 3rd frame 'x,y,originz,d' plus the stuck / no-progress events.
usage: trace.py <log> <trial> <bot> [frames]"""
import re, sys
log, R, B = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
N = int(sys.argv[4]) if len(sys.argv) > 4 else 330
on = False
intrial = False
out = []
k = 0
for ln in open(log, encoding='latin1'):
    m = re.search(r'===TRIAL r=(\d+)', ln)
    if m:
        intrial = int(m.group(1)) == R
        continue
    if not intrial:
        continue
    if re.search(r'TFBOT link slot=%d style=crouchjump node=482' % B, ln):
        on = True
        out.append('[LINK]')
        continue
    if not on:
        continue
    m = re.search(r'TFBOTZTEST status bot=%d .* pos=(-?\d+),(-?\d+),(-?\d+) ducking=(\d)' % B, ln)
    if m:
        if k % 3 == 0:
            out.append('%s,%s,%s%s' % (m.group(1), m.group(2), m.group(3), 'd' if m.group(4) == '1' else ''))
        k += 1
        if k >= N:
            break
        continue
    m = re.search(r'TFBOT (stuck|no-progress) slot=%d.*?(nudge \d+ [a-z -]+)?$' % B, ln.strip())
    if m:
        out.append('[%s %s]' % (m.group(1), m.group(2) or ''))
print(' '.join(out))
