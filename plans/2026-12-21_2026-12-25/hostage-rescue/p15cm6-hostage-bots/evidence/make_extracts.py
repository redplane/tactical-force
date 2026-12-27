#!/usr/bin/env python3
# usage: python make_extracts.py <full log> <extract out> : the lines of a bot hostage run that matter (the full engine logs are 1 to 3 MB and are not committed)
import re, sys
keep = re.compile(r'TFBOTH |TFBOTHTEST|TFROUND (end|start|live)|TFHOSTAGE (call|follow ent|unfollow|rescued|killed|end |end-text|flee|cowering|zones|round=|refuse|link|wait|blocked)|TFBOT split|TFBOT exp-|TFKILLMARK|TFNAV (stuck|no-progress|source|load)|TFBOT no-progress|logcheck')
src, dst = sys.argv[1], sys.argv[2]
n = 0
with open(src, 'rb') as f, open(dst, 'w', newline='\n') as o:
    for raw in f:
        line = raw.decode('latin-1').rstrip('\r\n')
        if keep.search(line):
            o.write(line[:300] + '\n')
            n += 1
print('%s: %d lines' % (dst, n))
