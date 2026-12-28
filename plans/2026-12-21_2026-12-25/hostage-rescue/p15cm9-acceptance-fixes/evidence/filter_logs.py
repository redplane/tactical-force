"""filter_logs.py <folder>: keeps in every *.txt log of the folder only the lines of the plan (TFHOSTAGE, TFBOTH, TFNAV, TFROUND, TFGAMERULES, TFPHYS, TFTEST, TFREVIEW, TFCREATE,
stage markers, self-test results, logcheck): the raw engine logs are tens of megabytes of per-frame lines and stay in the git-ignored .tools/instance/<tag>/."""
import os
import re
import sys

KEEP = re.compile(rb"^(TFHOSTAGE|TFBOTH|TFNAV|TFROUND|TFGAMERULES|TFPHYS|TFTEST|TFREVIEW|TFBOTFLANK|TFLOADOUT|TFCREATE|TFMODE|===|tf_\w+_selftest|TFBOTCHATTEST|TFCHATTEST|FAIL|logcheck|smoke-map|Stopped with|Program args|busiest|\d+ x )")
for name in os.listdir(sys.argv[1]):
    if not name.endswith(".txt") or name == "selftests-summary.txt":
        continue
    path = os.path.join(sys.argv[1], name)
    with open(path, "rb") as f:
        lines = f.read().split(b"\n")
    out = [l for l in lines if KEEP.match(l.lstrip(b"\r")) or b"selftest" in l and b"passed" in l]
    # the per-hostage wait lines of one stuck hostage repeat every second: keep the first 40 of each kind
    seen = {}
    final = []
    for l in out:
        k = l[:22]
        seen[k] = seen.get(k, 0) + 1
        if seen[k] <= 4000:
            final.append(l)
    with open(path, "wb") as f:
        f.write(b"\n".join(final) + b"\n")
    print(name, len(lines), "->", len(final))
