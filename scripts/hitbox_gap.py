#!/usr/bin/env python3
"""hitbox_gap.py - Tactical Force P15ct.9: how far the hit boxes the server traced are from the boxes the shooter's client drew.

The test build logs, with tf_dev_hitbox_shotlog 1:
  server (host engine.log): TFHITBOX served seed=S shooter=N player=P ctx=now|rewind lat=<ms> bot=<0|1> speed=<u/s> duck=<0|1> boxes=<group,x,y,z> ...
  client (the shooter's engine.log): TFHITBOX drawn seed=S player=P stair=<u> t=<time> cmd=<time> boxes=<group,x,y,z> ...
The two lines of one command share the seed and the target; the boxes are in the same order (the model's hit box order).

usage: python -I scripts/hitbox_gap.py --server <host engine.log> --client <shooter engine.log>=<shooter slot> [--client ...] [--label text] [--min-samples 30]
  prints per cell (target bot / human, stance, box class core / limb, shooter latency about 0 ms / about 100 ms) the samples, median, p90 and max gap in units, PASS / FAIL at p90 <= 2 u (core)
  and <= 4 u (limb) for a cell with at least --min-samples samples; stair samples (the client smoothed the target's origin over a stair, stair > 0.5 u) are dropped and counted.
  exit code 1 when a cell with enough samples fails, 2 on a usage error.
stance: standing (speed < 10, not ducked), running (speed >= 75, not ducked), crouched (ducked, speed < 10), crouch-walking (ducked, speed >= 10); anything else (walking) is not tabulated.
"""
import argparse
import math
import re
import sys
from collections import defaultdict

SERVED = re.compile(r"TFHITBOX served seed=(\d+) shooter=(\d+) player=(\d+) ctx=(\w+) lat=(-?\d+) (?:cg=(-?[\d.]+) age=(-?[\d.]+) )?bot=(\d) speed=(\d+) duck=(\d) boxes=(.*)")
DRAWN = re.compile(r"TFHITBOX drawn seed=(\d+) player=(\d+) stair=([\d.\-]+) t=([\d.\-]+) cmd=([\d.\-]+) boxes=(.*)")

CORE_LIMIT, LIMB_LIMIT = 2.0, 4.0


def parse_boxes(text):
    out = []
    for tok in text.split():
        parts = tok.split(",")
        if len(parts) != 4:
            continue
        try:
            out.append((int(parts[0]), float(parts[1]), float(parts[2]), float(parts[3])))
        except ValueError:
            continue
    return out


def stance(speed, duck):
    if duck:
        return "crouch-walking" if speed >= 10 else "crouched"
    if speed >= 75:
        return "running"
    if speed < 10:
        return "standing"
    return None


def box_class(group):
    if group == 8:
        return None
    return "limb" if 4 <= group <= 7 else "core"


def percentile(values, p):
    if not values:
        return 0.0
    v = sorted(values)
    k = (len(v) - 1) * p
    lo = int(math.floor(k))
    hi = int(math.ceil(k))
    return v[lo] + (v[hi] - v[lo]) * (k - lo)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--server", required=True, action="append", help="host engine.log holding TFHITBOX served lines")
    ap.add_argument("--client", required=True, action="append", help="<engine.log>=<shooter slot>")
    ap.add_argument("--label", default="")
    ap.add_argument("--min-samples", type=int, default=30)
    ap.add_argument("--lat", default="", help="label the whole run with this latency bucket (the engine's per-packet ping jumps about on loopback: the run is set up with fakelag 0 or 100)")
    args = ap.parse_args()

    served = defaultdict(list)	# (shooter, seed, player) -> [record]
    for path in args.server:
        with open(path, "r", errors="replace") as f:
            for line in f:
                m = SERVED.search(line)
                if not m:
                    continue
                seed, shooter, player, ctx, lat, cg, age, bot, speed, duck, boxes = m.groups()
                served[(int(shooter), int(seed), int(player))].append(dict(ctx=ctx, lat=int(lat), cg=float(cg) if cg else None, bot=int(bot), speed=int(speed), duck=int(duck), boxes=parse_boxes(boxes)))

    cells = defaultdict(lambda: dict(samples=set(), gaps=[]))
    paired = stair_dropped = unpaired = other_stance = 0
    clock = []
    for spec in args.client:
        if "=" not in spec:
            print("--client needs <log>=<shooter slot>", file=sys.stderr)
            return 2
        path, slot = spec.rsplit("=", 1)
        shooter = int(slot)
        used = defaultdict(int)
        with open(path, "r", errors="replace") as f:
            for line in f:
                m = DRAWN.search(line)
                if not m:
                    continue
                seed, player, stair, t, cmd, boxes = m.groups()
                key = (shooter, int(seed), int(player))
                recs = served.get(key)
                if not recs or used[key] >= len(recs):
                    unpaired += 1
                    continue
                rec = recs[used[key]]
                used[key] += 1
                if float(stair) > 0.5:
                    stair_dropped += 1
                    continue
                st = stance(rec["speed"], rec["duck"])
                if st is None:
                    other_stance += 1
                    continue
                drawn = parse_boxes(boxes)
                if rec.get("cg") is not None and rec["cg"] > 0:
                    clock.append((rec["cg"] - float(cmd)) * 1000.0)
                if len(drawn) != len(rec["boxes"]):
                    unpaired += 1
                    continue
                paired += 1
                lat = args.lat or ("0ms" if rec["lat"] < 40 else ("100ms" if rec["lat"] >= 70 else "other"))
                target = "bot" if rec["bot"] else "human"
                sid = (shooter, int(seed), int(player), used[key])
                for (gd, xd, yd, zd), (gs, xs, ys, zs) in zip(drawn, rec["boxes"]):
                    cls = box_class(gs)
                    if cls is None:
                        continue
                    gap = math.sqrt((xd - xs) ** 2 + (yd - ys) ** 2 + (zd - zs) ** 2)
                    cell = cells[(target, st, cls, lat)]
                    cell["samples"].add(sid)
                    cell["gaps"].append(gap)

    failed = False
    print("hitbox_gap %s: paired=%d stair-dropped=%d (not tabulated: walking %d, unpaired %d)" % (args.label, paired, stair_dropped, other_stance, unpaired))
    print("%-6s %-15s %-5s %-6s %8s %8s %8s %8s %8s  %s" % ("target", "stance", "class", "lat", "samples", "boxes", "median", "p90", "max", "result"))
    for key in sorted(cells):
        target, st, cls, lat = key
        c = cells[key]
        g = c["gaps"]
        n = len(c["samples"])
        p90 = percentile(g, 0.9)
        limit = CORE_LIMIT if cls == "core" else LIMB_LIMIT
        if n < args.min_samples:
            res = "n<%d" % args.min_samples
        elif p90 <= limit:
            res = "PASS"
        else:
            res = "FAIL"
            failed = True
        print("%-6s %-15s %-5s %-6s %8d %8d %8.2f %8.2f %8.2f  %s" % (target, st, cls, lat, n, len(g), percentile(g, 0.5), p90, max(g), res))
    if clock:
        print("clock error (the server's rebuilt client time minus the client's own time at the command), ms: n=%d mean %.1f median %.1f p10 %.1f p90 %.1f" % (len(clock), sum(clock) / len(clock), percentile(clock, 0.5), percentile(clock, 0.1), percentile(clock, 0.9)))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
