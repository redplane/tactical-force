# generates the p15k evidence cfgs (run from the worktree root): python gen_cfgs.py <dist tactical-force dir>
import sys
out = sys.argv[1]
HEAD = '''developer 2
fps_max 60
alias w10 "wait;wait;wait;wait;wait;wait;wait;wait;wait;wait"
alias w100 "w10;w10;w10;w10;w10;w10;w10;w10;w10;w10"
alias w300 "w100;w100;w100"
alias tap_reload "+reload;wait;wait;wait;-reload"
alias tap_attack "+attack;wait;wait;wait;-attack"
w300;w300
'''
def case(c, e, expect, client, real_input):
    L = []
    t = 'tf_test_emptyweapon %d ' % client
    L.append('echo ===CASE %s client %d' % (c, client))
    L.append(t + 'setup ' + c.lower()[0])
    L.append('w100')
    L.append('w300;w100')
    L.append(t + 'report hold')
    L.append('screenshot')
    return L
def seq(client, real):
    t = 'tf_test_emptyweapon %d ' % client
    press = (lambda b: ['tap_' + b]) if real else (lambda b: [t + 'press ' + b + ' 0.2'])
    L = []
    for c in 'abcdf':
        L += ['echo ===CASE %s client %d' % (c.upper(), client), t + 'setup ' + c, 'w100', 'w300;w100', t + 'report hold', 'w10', 'screenshot', 'w10;w10']
        if c in 'bf':
            L += press('reload') + ['w300;w300', t + 'report reload']
        if c == 'd':
            L += ['slot1', 'w100', t + 'report hold']
    # E: the bot hook
    L += ['echo ===CASE E client %d' % client, t + 'owner bot', t + 'setup a', 'w100', 'w300', t + 'report switch',
          t + 'setup b', 'w100', 'w300', t + 'report reload', t + 'owner auto']
    # G: AWP zoomed, fire the last round
    L += ['echo ===CASE G client %d' % client, t + 'setup g', 'w100', 'w100', 'screenshot', 'w10;w10'] + press('attack') + ['w100;w100', 'w100', t + 'report hold', 'w10', 'screenshot', 'w10;w10'] + press('reload') + ['w100', t + 'report reload', 'w10', 'screenshot', 'w10;w10']
    # P15j weapons: AK-47 (case c) and MAC-10 (case m), both trigger modes
    for cs in 'cm':
        for mode in ('semi', 'full-auto'):
            L += ['echo ===CASE %s %s client %d' % (cs.upper(), mode, client), t + 'setup ' + cs, 'w100', t + 'mode ' + mode, 'w300', t + 'report hold']
            if cs == 'm' and mode == 'full-auto':
                # fire held until the magazine is empty and well beyond (P15j developer's observation: TFRELOADQ auto at an empty clip)
                L += ['echo ===CASE M hold-fire client %d' % client, t + 'setup m', 'w100', t + 'mode full-auto'] + (['+attack', 'w300;w300;w300', '-attack'] if real else [t + 'press attack 8']) + ['w300', t + 'report hold']
            if cs == 'm':
                L += press('reload') + ['w300;w300', t + 'report reload']
    return L
sp = HEAD + '\n'.join(seq(1, True) + ['echo ===CASE H', 'tf_test_nextweapon 1', 'w100', 'quit']) + '\n'
open(out + '/p15k_sp.cfg', 'w').write(sp)
mp = HEAD + 'w300\n' + '\n'.join(seq(1, True) + ['echo ===WAIT for client 2'] + ['w300'] * 10 + seq(2, False) + ['echo ===CASE H', 'tf_test_nextweapon 1', 'tf_test_nextweapon 2', 'w100', 'quit']) + '\n'
open(out + '/p15k_mp_host.cfg', 'w').write(mp)

NL = chr(10)
c2 = ['fps_max 30', 'alias w10 "wait;wait;wait;wait;wait;wait;wait;wait;wait;wait"', 'alias w100 "w10;w10;w10;w10;w10;w10;w10;w10;w10;w10"', 'w100;w100;connect 127.0.0.1:27128', 'w100;' * 400]
open(out + '/p15k_mp_c2.cfg', 'w').write(NL.join(c2) + NL)