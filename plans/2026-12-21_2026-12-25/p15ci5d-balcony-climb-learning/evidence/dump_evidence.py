"""Write the compact evidence of a barrel run: header, summary.py output, trace.py per trial and bot. usage: dump_evidence.py <log> <out> <title> <trials> <bots...>"""
import sys, subprocess, os
log, out, title, trials = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])
bots = [int(b) for b in sys.argv[5:]] or [2]
here = os.path.dirname(os.path.abspath(__file__))
py = sys.executable
with open(out, 'w', encoding='utf-8', newline='\n') as f:
    f.write('# ' + title + '\n')
    for ln in open(log, encoding='latin1'):
        if 'TFNAV source=' in ln or 'TFBOT highground' in ln:
            f.write(ln.strip() + '\n')
            break
    f.write(subprocess.run([py, '-I', os.path.join(here, 'summary.py'), log], capture_output=True, text=True).stdout)
    for r in range(1, trials + 1):
        for b in bots:
            f.write('== trial %d bot %d\n' % (r, b))
            f.write(subprocess.run([py, '-I', os.path.join(here, 'trace.py'), log, str(r), str(b), '400'], capture_output=True, text=True).stdout)
print('wrote', out)
