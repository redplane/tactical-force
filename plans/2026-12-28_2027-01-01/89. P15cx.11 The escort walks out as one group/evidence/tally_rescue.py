#!/usr/bin/env python
"""P15cx.6 tally: per round of an engine.log of a natural hostage round run (Default or Ghost on a cs_ map).
usage: python -I tally_rescue.py <engine-log> [--skip N]  (skip: the first N rounds do not count: the bots were still joining)
One block per round: result, hostages rescued (by a leader / alone) with the round time of each, collect facts, lead-through uses, stall calls, waits, at30 facts."""
import re
import sys
import collections


def main():
    path = sys.argv[1]
    skip = 0
    if '--skip' in sys.argv:
        skip = int(sys.argv[sys.argv.index('--skip') + 1])
    rounds = []
    cur = None
    pending = (None, None)
    start_players = 0
    for line in open(path, encoding='utf-8', errors='replace'):
        line = line.rstrip()
        m = re.search(r'TFROUND start round=(\d+) players=(\d+)', line)
        if m:
            start_players = int(m.group(2))
            continue
        m = re.search(r'TFROUND live round=(\d+) .*t=([\d.]+)', line)
        if m:
            cur = dict(players=start_players, round=int(m.group(1)), live=float(m.group(2)), end=None, why=None, winner=None, hostages=pending[0], target=pending[1],
                       roles=None, rescued=[], killed=[], collects=[], collect_end=[], task_changes=collections.Counter(), through=0, through_lines=[],
                       stall=0, unreach=0, waits=0, waited=0, middle=0, route_why=collections.Counter(), at30=None, at30slots=[], lead_wait=collections.Counter(),
                       replace=[], guard_replace=0, follow_why=collections.Counter(), guard_lines=0, leash_ignore=0, leash_fight=0, leash_back=0, handovers=0,
                       thr_end=[], switched=0, long_collect=0, stop1=0, follow=[], follow_runmax={}, follow_over=0, follow_alone=[], holds=0, clearers=[], gate=collections.Counter(), fight_lines=0, ho=[], trips=[], cover=0, at30state=[])
            rounds.append(cur)
            continue
        m = re.search(r'TFHOSTAGE target round=(\d+) hostages=(\d+) target=(\d+)', line)
        if m:
            pending = (int(m.group(2)), int(m.group(3)))
            if cur is not None and cur['end'] is None and cur['hostages'] is None:
                cur['hostages'], cur['target'] = pending
            continue
        if cur is None:
            continue
        m = re.search(r'TFROUND end winner=(\w+) why=([\w-]+) round=(\d+) .*t=([\d.]+)', line)
        if m:
            cur['winner'], cur['why'], cur['end'] = m.group(1), m.group(2), float(m.group(4))
            continue
        if cur['end'] is not None and not line.startswith('TFHOSTAGE rescued'):
            # lines after the end of the round belong to the next one, except the end-of-round summaries
            if not (line.startswith('TFBOTFLANK route-round') or line.startswith('TFHOSTAGE follow-stats') or line.startswith('TFBOTFLANK stats')):
                continue
        m = re.search(r'TFHOSTAGE target round=(\d+) hostages=(\d+) target=(\d+)', line)
        if m:
            cur['hostages'], cur['target'] = int(m.group(2)), int(m.group(3))
        elif line.startswith('TFBOTH roles rescuers=') and 'why=' not in line:
            cur['roles'] = line[len('TFBOTH roles '):][:110]
        elif line.startswith('TFHOSTAGE rescued '):
            m = re.search(r'ent=(\d+) leader=(\d+) .*rescued=(\d+)/(\d+) .*t=([\d.]+)', line)
            if m:
                cur['rescued'].append((int(m.group(1)), int(m.group(2)), float(m.group(5)) - cur['live']))
        elif line.startswith('TFHOSTAGE killed '):
            m = re.search(r'ent=(\d+) by=(\d+) team=(\w+) .*t=([\d.]+)', line)
            if m:
                cur['killed'].append((int(m.group(1)), m.group(3), float(m.group(4)) - cur['live']))
        elif line.startswith('TFBOTH collect slot='):
            m = re.search(r'slot=(\d+) task=(\w+) keep=(\d+) ent=(\d+) ring=(\d+) followers=(\d+) since-first=([\d.]+)', line)
            if m:
                cur['collects'].append((int(m.group(1)), m.group(2), float(m.group(7))))
                if m.group(2) in ('goto', 'call') and float(m.group(7)) > 20.0:
                    cur['long_collect'] += 1
        elif line.startswith('TFBOTH collect-end '):
            m = re.search(r'slot=(\d+) followers=(\d+) why=([\w-]+) since-first=([\d.]+)', line)
            if m:
                cur['collect_end'].append((int(m.group(1)), int(m.group(2)), m.group(3), float(m.group(4))))
        elif line.startswith('TFBOTH task slot='):
            m = re.search(r'slot=(\d+) task=(\w+) ent=(\d+) followers=(\d+)', line)
            if m and m.group(2) in ('goto', 'call') and int(m.group(4)) >= 1:
                cur['task_changes'][(int(m.group(1)), int(m.group(3)))] += 1
        elif line.startswith('TFBOTH lead-through slot=') and 'why=' in line and 'result=' not in line:
            cur['through'] += 1
            cur['through_lines'].append(line[len('TFBOTH lead-through '):][:90])
        elif line.startswith('TFBOTH lead-through-end'):
            cur['thr_end'].append(line[len('TFBOTH lead-through-end '):][:70])
        elif line.startswith('TFBOTH lead-fight slot=') and 'stop=' in line:
            cur['fight_lines'] += 1
            if 'stop=1' in line:
                cur['stop1'] += 1
        elif line.startswith('TFHOSTAGE handover '):
            mm = re.search(r'dist=([\d.]+)m', line)
            if mm:
                cur['ho'].append(float(mm.group(1)))
        elif line.startswith('TFBOTH second-trip'):
            cur['trips'].append(line[len('TFBOTH second-trip '):][:60])
        elif line.startswith('TFBOTH guard-cover'):
            cur['cover'] += 1
        elif line.startswith('TFBOTH group-walk'):
            mm = re.search(r'guide=(\d+) guide-along=([-\d.]+) first=([-\d.]+) last=([-\d.]+) rescuer-along=([-\d.]+) point=([-\d.]+) hostages=(\d+) lag-hold=(\d)', line)
            if mm and int(mm.group(7)) > 0 and int(mm.group(1)) > 0:
                gd, ga, fa, la, ra, pa = int(mm.group(1)), float(mm.group(2)), float(mm.group(3)), float(mm.group(4)), float(mm.group(5)), float(mm.group(6))
                rs_ = int(re.search(r'rescuer=(\d+)', line).group(1))
                cnt = cur.setdefault('gwc', {}).get(rs_, 0)
                cur['gwc'][rs_] = cnt + 1
                ok = gd > 0 and ga >= fa - 2.0 and la >= ra - 2.0 and (pa < 0.5 or pa >= ga - 0.5)
                if cnt >= 3:  # the first 6 s of a move (forming up) are not counted; a 2 m tolerance
                    cur.setdefault('gw', []).append((ok, ga - fa, (ga + 8 - pa) if pa > 0.5 else None, la - ra))
        elif line.startswith('TFBOTH group rescuer') and 'state=moving' in line:
            cur.setdefault('gmove', []).append(line[18:80])
        elif line.startswith('TFBOTH group collect-end'):
            cur.setdefault('gce', []).append(line[25:50])
        elif line.startswith('TFBOTH guide rescuer'):
            mm2 = re.search(r'rescuer=(\d+)', line)
            if mm2: cur.setdefault('gwc', {})[int(mm2.group(1))] = 0
            cur.setdefault('gchg', []).append(line[19:80])
        elif line.startswith('TFBOTFLANK at30-group'):
            cur['at30g'] = line[22:120]
        elif line.startswith('TFBOTH group-stop'):
            cur.setdefault('gstop', []).append(line[18:80])
        elif line.startswith('TFBOTH ghost-group'):
            mm = re.search(r'size=(\d+) .*spread-max=([\d.]+) pace=(\d) members=(\S+)', line)
            if mm:
                cur.setdefault('gg', []).append((int(mm.group(1)), float(mm.group(2)), int(mm.group(3)), mm.group(4)))
        elif line.startswith('TFBOTH lead-stop'):
            cur.setdefault('lstop',[]).append(line[17:80])
        elif line.startswith('TFBOTH stuck-escape'):
            cur.setdefault('esc',[]).append(line[20:70])
        elif line.startswith('TFBOTH lead-stuck'):
            cur.setdefault('lstuck',[]).append(line[18:90])
        elif line.startswith('TFBOTH follow slot='):
            mm = re.search(r'slot=(\d+) route=\d+ my=([-\d.]+) front=([-\d.]+) gap=([-\d.]+) move=(\w+) why=(\S*)', line)
            if mm:
                sl, my, fr, gap, mv, why = int(mm.group(1)), float(mm.group(2)), float(mm.group(3)), float(mm.group(4)), mm.group(5), mm.group(6)
                if fr > 0.5:
                    cur['follow_runmax'][sl] = max(cur['follow_runmax'].get(sl, 0.0), fr)
                    if mv == 'walk':
                        cur['follow'].append(gap)
                    if mv in ('walk','hold') and gap >= 0:
                        cur.setdefault('gapall',[]).append(gap)
                if mv == 'hold':
                    cur['holds'] += 1
                if mv == 'alone':
                    cur['follow_alone'].append(why)
                elif mv == 'walk' and my > cur['follow_runmax'].get(sl, 0.0) + 1.0:
                    cur['follow_over'] += 1
        elif line.startswith('TFBOTH clearers '):
            cur['clearers'].append(line[len('TFBOTH clearers '):][:60])
        elif line.startswith('TFBOTH rescuer-gate'):
            mm = re.search(r'refused=(\S+)', line)
            if mm:
                cur['gate'][mm.group(1)] += 1
        elif line.startswith('TFBOTH stall-call '):
            cur['stall'] += 1
        elif line.startswith('TFBOTH unreachable slot='):
            cur['unreach'] += 1
        elif line.startswith('TFBOTH rescuer-wait'):
            cur['waits'] += 1
        elif line.startswith('TFBOTH rescuer-route '):
            m = re.search(r'why=(\w[\w-]*)', line)
            if m:
                cur['route_why'][m.group(1)] += 1
                if m.group(1) == 'waited':
                    cur['waited'] += 1
                if m.group(1) == 'switched':
                    cur['switched'] += 1
        elif line.startswith('TFBOTH lead-wait slot='):
            m = re.search(r'slot=(\d+) in-zone followers=(\d+)', line)
            if m and int(m.group(2)) > 0:
                cur['lead_wait'][int(m.group(1))] += 1
        elif line.startswith('TFBOTH rescuer-replace'):
            cur['replace'].append(line[len('TFBOTH rescuer-replace '):][:70])
        elif line.startswith('TFBOTH guard-replace'):
            cur['guard_replace'] += 1
        elif line.startswith('TFBOTH guard slot='):
            cur['guard_lines'] += 1
        elif line.startswith('TFBOTH rescuer-leash') or line.startswith('TFBOTH guard-fight'):
            if 'action=ignore' in line:
                cur['leash_ignore'] += 1
            else:
                cur['leash_fight'] += 1
        elif line.startswith('TFBOTH leash slot='):
            cur['leash_back'] += 1
        elif line.startswith('TFHOSTAGE follow-stats'):
            m = re.search(r'why=([\w-]+)', line)
            if m:
                cur['follow_why'][m.group(1)] += 1
        elif line.startswith('TFBOTFLANK at30 round='):
            cur['at30'] = line[len('TFBOTFLANK at30 '):][:120]
        elif line.startswith('TFBOTFLANK at30 slot='):
            cur['at30slots'].append(line[len('TFBOTFLANK at30 '):][:100])
            mm = re.search(r'role=rescuer state=(\S+)', line)
            if mm:
                cur['at30state'].append(mm.group(1))
    counted = [r for r in rounds if r['players'] >= 10 and r['why'] != 'dev'][skip:]
    tot_rescued = tot_rescue_wins = n_complete = 0
    print('file', path, 'rounds parsed', len(rounds), 'skipped', skip)
    for r in counted:
        if r['end'] is None:
            print('--- round', r['round'], 'NOT COMPLETE (cut by the end of the run)')
            continue
        n_complete += 1
        by_leader = [x for x in r['rescued'] if x[1] > 0]
        alone = [x for x in r['rescued'] if x[1] == 0]
        tot_rescued += len(r['rescued'])
        if r['why'] == 'hostages-rescued':
            tot_rescue_wins += 1
        dur = r['end']  # the end line's t= is the round clock
        print('--- round %d (players %d)  %s won by %s  %.0f s  hostages=%s target=%s' % (r['round'], r['players'], r['winner'], r['why'], dur, r['hostages'], r['target']))
        print('    roles: %s' % r['roles'])
        print('    rescued %d (leader %d, alone %d) at %s | killed %d at %s' % (len(r['rescued']), len(by_leader), len(alone), ['%.0f' % x[2] for x in r['rescued']], len(r['killed']), ['%.0f(%s)' % (x[2], x[1]) for x in r['killed']]))
        ce = r['collect_end']
        print('    collect-end %s | collect lines>20 s %d | max task changes per (slot,hostage) %d | unreachable %d | stall-calls %d' % (
            [(c[0], c[2], c[3]) for c in ce], r['long_collect'], max(r['task_changes'].values()) if r['task_changes'] else 0, r['unreach'], r['stall']))
        print('    lead-through %d %s ends %s | lead-wait in-zone lines %s' % (r['through'], r['through_lines'][:3], r['thr_end'][:3], dict(r['lead_wait'])))
        print('    rescuer-wait lines %d | why=waited %d | route picks %s | replace %s | guard-replace %d | guard lines %d' % (r['waits'], r['waited'], dict(r['route_why']), r['replace'], r['guard_replace'], r['guard_lines']))
        print('    follow-stats why: %s | leash ignore %d fight %d back %d' % (dict(r['follow_why']), r['leash_ignore'], r['leash_fight'], r['leash_back']))
        print('    at30: %s | rescuer states %s' % (r['at30'], r['at30state']))
        gw = r.get('gw', [])
        if gw or r.get('gce'):
            okp = 100.0 * sum(1 for x in gw if x[0]) / len(gw) if gw else -1
            print('    group: walk lines %d order-ok %.0f%% | guide-ahead-of-first median %s m | collect-end %s | moving %s | guide changes %s | at30-group %s | stuck>=9s %d escapes %s | group-stop %d' % (len(gw), okp, ('%.1f' % sorted(x[1] for x in gw)[len(gw)//2]) if gw else '-', r.get('gce', [])[:3], r.get('gmove', [])[:3], [c[-30:] for c in r.get('gchg', [])][:4], r.get('at30g', '-'), sum(1 for x in r.get('lstuck', []) if 'skip-node' in x), r.get('esc', [])[:3], len(r.get('gstop', []))))
        gg = r.get('gg', [])
        if gg:
            import statistics
            members = {}
            for sz, sp, pc, mem in gg:
                for it in mem.split(','):
                    a2, d2 = it.split(':')
                    members.setdefault(a2, []).append(float(d2))
            med = {k: round(statistics.median(v), 1) for k, v in members.items()}
            far = {}
            for k in members:
                run = 0; mx = 0
                for d2 in members[k]:
                    run = run + 2 if d2 > 15 else 0
                    mx = max(mx, run)
                far[k] = mx
            print('    ghost-group: lines %d size median %s spread-max median %.1f max %.1f | member median dist m %s | longest >15 m run (s) %s | pace hold lines %d slow %d' % (len(gg), statistics.median(x[0] for x in gg), statistics.median(x[1] for x in gg), max(x[1] for x in gg), med, far, sum(1 for x in gg if x[2] == 2), sum(1 for x in gg if x[2] == 1)))
        ga = sorted(r.get('gapall', []))
        print('    gap(all follow lines, m): n=%d p10/median/p90/max %s | lead-stop %d %s | lead-stuck %d %s' % (len(ga), ('%.0f/%.0f/%.0f/%.0f' % (ga[len(ga)//10], ga[len(ga)//2], ga[min(len(ga)-1, len(ga)*9//10)], ga[-1])) if ga else '-', len(r.get('lstop', [])), r.get('lstop', [])[:2], len(r.get('lstuck', [])), r.get('lstuck', [])[:2]))
        fl = sorted(r['follow'])
        print('    follow: walk lines %d gap min/median/max %s | hold lines %d | my beyond the running front %d | alone %s | clearers lines %d %s | rescuer-gate %s' % (len(fl), ('%.0f/%.0f/%.0f' % (fl[0], fl[len(fl)//2], fl[-1])) if fl else '-', r['holds'], r['follow_over'], r['follow_alone'], len(r['clearers']), [c[-22:] for c in r['clearers'][:2]], dict(r['gate'])))
        print('    lead-fight lines %d (stop=1: %d) | hand-overs %s (beyond 10 m: %d) | second trips %s | guard-cover %d' % (r['fight_lines'], r['stop1'], r['ho'], sum(1 for x in r['ho'] if x > 10.0), r['trips'], r['cover']))
    print('== complete rounds counted %d | hostages rescued %d | rounds won by hostages-rescued %d' % (n_complete, tot_rescued, tot_rescue_wins))


main()
