import sys
# usage: mkcfg.py out.cfg "head,x,y,z,yaw,dist[,extra]" ...   (extra may hold pitch=..: not used)
out = sys.argv[1]
shots = sys.argv[2:]
L = ['alias w10 "wait;wait;wait;wait;wait;wait;wait;wait;wait;wait"',
     'alias w100 "w10;w10;w10;w10;w10;w10;w10;w10;w10;w10"',
     'alias w300 "w100;w100;w100"',
     'developer 2', 'sv_cheats 1', 'fps_max 60', 'w300', 'god', 'notarget', 'tf_npc_attack 0', 'tf_npc_killall', 'w100']
for i, s in enumerate(shots):
    if s.startswith('RAW:'):
        L += s[4:].split('|') + ['w100', 'echo P14J_SHOT %d %s' % (i, s), 'screenshot', 'w10']
        continue
    f = s.split(',')
    head, x, y, z, yaw, dist = f[:6]
    extra = f[6] if len(f) > 6 else ''
    L += ['tf_npc_killall', 'tf_dev_npc_head ' + head, 'tf_dev_setpos %s %s %s %s' % (x, y, z, yaw), 'w10',
          'tf_npc_spawn 1 dist=%s mission=defend %s' % (dist, extra), 'w100', 'echo P14J_SHOT %d %s' % (i, s), 'screenshot', 'w10']
L += ['echo P14J_DONE', 'quit']
open(out, 'w').write('\n'.join(L) + '\n')
