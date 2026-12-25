"""Trip results of a run_rounds log: arrivals, expected (T80) vs real time, give-ups, load line. usage: trips.py <host.log>..."""
import re, sys, statistics
for log in sys.argv[1:]:
    arr = []; res = {}
    load = ''
    for ln in open(log, encoding='latin1'):
        if 'TFCLIMB load' in ln and not load:
            load = ln.strip()[:100]
        m = re.search(r'TFCLIMB trip bot=\d+ .* phase=(\w+) result=(\w+) s=([\d.]+) expected=([\d.]+) p=([\d.]+)', ln)
        if m:
            res[m.group(2)] = res.get(m.group(2), 0) + 1
            if m.group(2) == 'arrived':
                arr.append((float(m.group(3)), float(m.group(4)), float(m.group(5))))
    if arr:
        err = [abs(a - e) / max(e, 1.0) for a, e, p in arr]
        over = sum(1 for a, e, p in arr if a > e)
        print('%-28s %s' % (log.split('/')[-2], load))
        print('   trips %s; arrivals %d: real %.1f s mean, expected(T80) %.1f s mean, mean |real-expected|/expected %.2f, arrivals slower than T80: %d, mean p %.2f' % (res, len(arr), statistics.mean(a for a, e, p in arr), statistics.mean(e for a, e, p in arr), statistics.mean(err), over, statistics.mean(p for a, e, p in arr)))
