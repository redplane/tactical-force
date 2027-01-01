import subprocess, sys, time, os, re, shutil
W = r'D:\big-projects\hl-p15cx2'
PS = r"Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -like 'D:\big-projects\hl-p15cx2\dist\*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }"


def kill_game():
    subprocess.run(['powershell', '-NoProfile', '-Command', PS], capture_output=True)


def main():
    mp, cfg, rounds, out = sys.argv[1], sys.argv[2], int(sys.argv[3]), sys.argv[4]
    extra = sys.argv[5:]
    maxwall = float(os.environ.get('MAXWALL', '2400'))
    skip = int(os.environ.get('SKIPROUNDS', '0'))  # rounds at the start that do not count (bots still joining)
    log = os.path.join(W, 'dist', 'x64', 'engine.log')
    for attempt in range(3):
        if run_once(mp, cfg, rounds, out, extra, maxwall, skip, log):
            return
        print('attempt', attempt, 'crashed or ended early: again')
    print('gave up')


def run_once(mp, cfg, rounds, out, extra, maxwall, skip, log):
    kill_game()
    time.sleep(1)
    if os.path.exists(log):
        try:
            os.remove(log)
        except Exception as e:
            print('rm', e)
    env = dict(os.environ, TF_EXPECT_KIND='test', TF_LOADOUT_DIR=os.path.join(W, '.tools', 'loadout'), TF_NO_MOUSE='1')
    cmd = r'scripts\run.bat x64 +maxplayers 16 +map %s %s +exec %s' % (mp, ' '.join(extra), cfg)
    os.makedirs(os.path.join(W, '.tools', 'runs6'), exist_ok=True)
    p = subprocess.Popen(['cmd', '/c', cmd], cwd=W, env=env, stdout=open(os.path.join(W, '.tools', 'runs6', out + '.stdout'), 'w'), stderr=subprocess.STDOUT)
    t0 = time.time()
    done = False
    while time.time() - t0 < maxwall:
        time.sleep(5)
        if p.poll() is not None:
            print('process ended')
            break
        try:
            txt = open(log, encoding='utf-8', errors='replace').read()
        except Exception:
            continue
        m = re.search(r'TFROUND start round=\d+ players=(?:1\d|[2-9]\d)', txt)
        ends = len(re.findall(r'TFROUND end winner=\w+ why=(?!dev)', txt[m.start():])) if m else 0
        if ends >= rounds + skip:
            time.sleep(4)
            done = True
            break
    kill_game()
    time.sleep(3)
    try:
        shutil.copy(log, os.path.join(W, '.tools', 'runs6', out))
    except Exception as e:
        print('copy', e)
    print('done', done, 'wall', round(time.time() - t0))
    crashed = False
    try:
        crashed = 'Crash: address' in open(log, encoding='utf-8', errors='replace').read()
    except Exception:
        pass
    return done or not crashed


main()
