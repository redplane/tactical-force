#!/usr/bin/env python
r"""dust2cz_climbs.py - edits the SyPB waypoint file de_dust2_cz.pwf so bots climb the ramp ledge (430 -> 431 -> 429) and the 36 x 36 crate (173 -> 172 -> 461) reliably; the B-site crates (367 -> 368 -> 360) are left as they are (plan: dust2cz-waypoint-climbs, 2026-12-24).

Usage: python -I scriptsssets\dust2cz_climbs.py <original.pwf> <patched.pwf>
The original must be the unmodified SyPB_Waypoint file (SHA-256 ORIG_SHA256); the output is the file whose SHA-256 import-dev-assets.bat pins.
Format: "PODWAY!" version 7, 80 byte header (node count at +12), 204 byte records (tf_nav_pwf.cpp / SyPB Path):
  +0 index, +4 flags, +8 origin xyz, +20 radius, +24 camp 16 bytes, +40 int16 link[8], +56 uint16 linkflags[8], +72 vec3 velocity[8], +168 int32 distance[8], +200 vis 4 bytes.
Link flag 1 = jump. The output is deterministic. The .pwf is third-party data (Apache-2.0, SyPB_Waypoint) and is never committed.
"""
import hashlib, math, struct, sys

ORIG_SHA256 = "67888927203d89357ffddae28f33507b508a0aff5abc68c30d2052c5957bcb70"
HS, RS = 80, 204


class Pwf:
    """8 link slots per node kept exactly as in the file (an unused slot keeps its bytes), so an untouched file packs back byte for byte"""

    def __init__(self, data):
        self.head = bytearray(data[:HS])
        n = struct.unpack_from("<i", data, 12)[0]
        if len(data) != HS + n * RS:
            raise SystemExit("size mismatch")
        self.nodes = [dict(raw=bytearray(data[HS + i * RS: HS + (i + 1) * RS])) for i in range(n)]

    # field access on the raw record
    def org(self, i):
        return list(struct.unpack_from("<3f", self.nodes[i]["raw"], 8))

    def slots(self, i):
        r = self.nodes[i]["raw"]
        return {struct.unpack_from("<h", r, 40 + s * 2)[0]: s for s in range(8) if struct.unpack_from("<h", r, 40 + s * 2)[0] >= 0}

    def dist3(self, a, b):
        return int(round(math.dist(self.org(a), self.org(b))))

    def add_node(self, org, flags=0, rad=0.0, like=None):
        r = bytearray(RS)
        struct.pack_into("<iI", r, 0, len(self.nodes), flags)
        struct.pack_into("<3f", r, 8, *map(float, org))
        struct.pack_into("<f", r, 20, float(rad))
        for s in range(8):
            struct.pack_into("<h", r, 40 + s * 2, -1)
        if like is not None:
            r[200:204] = self.nodes[like]["raw"][200:204]
        self.nodes.append(dict(raw=r))
        return len(self.nodes) - 1

    def move_node(self, i, org):
        struct.pack_into("<3f", self.nodes[i]["raw"], 8, *map(float, org))

    def link(self, a, b, flags=0, vel=None, dist=None):
        """add or replace the link a -> b (jump = flags 1); the distance is the 3D distance unless given; a jump velocity is the horizontal direction x 130"""
        r = self.nodes[a]["raw"]
        sl = self.slots(a)
        if b in sl:
            s = sl[b]
        else:
            free = [s for s in range(8) if struct.unpack_from("<h", r, 40 + s * 2)[0] < 0]
            if not free:
                raise SystemExit("node %d has no free link slot" % a)
            s = free[0]
        if vel is None:
            vel = [0.0, 0.0, 0.0]
            if flags & 1:
                o1, o2 = self.org(a), self.org(b)
                h = math.hypot(o2[0] - o1[0], o2[1] - o1[1]) or 1.0
                vel = [(o2[0] - o1[0]) / h * 130.0, (o2[1] - o1[1]) / h * 130.0, 0.0]
        struct.pack_into("<h", r, 40 + s * 2, b)
        struct.pack_into("<H", r, 56 + s * 2, flags)
        struct.pack_into("<3f", r, 72 + s * 12, *vel)
        struct.pack_into("<i", r, 168 + s * 4, self.dist3(a, b) if dist is None else dist)

    def unlink(self, a, b):
        r = self.nodes[a]["raw"]
        s = self.slots(a).get(b)
        if s is None:
            return
        struct.pack_into("<h", r, 40 + s * 2, -1)
        struct.pack_into("<H", r, 56 + s * 2, 0)
        struct.pack_into("<3f", r, 72 + s * 12, 0.0, 0.0, 0.0)
        struct.pack_into("<i", r, 168 + s * 4, 0)

    def refresh_distances(self, moved):
        """recompute the distance of every link of a moved node and of every link into it (a jump link keeps its flags)"""
        for i in range(len(self.nodes)):
            r = self.nodes[i]["raw"]
            for b, s in self.slots(i).items():
                if i in moved or b in moved:
                    struct.pack_into("<i", r, 168 + s * 4, self.dist3(i, b))

    def pack(self):
        out = bytearray(self.head)
        struct.pack_into("<i", out, 12, len(self.nodes))
        for n in self.nodes:
            out += n["raw"]
        return bytes(out)


def edits(p):
    """the three climbs; see plans/2026-12-21_2026-12-25/dust2cz-waypoint-climbs/implementation-plan.md for the geometry (crate and ledge heights measured in the BSP)"""
    # 1. B-site crates, 367 -> 368 -> 360: NOT edited. Measured before and after (strict link trials, planner-routed trials): it passes 12 of 12 from three run-ups with 2 to 3
    #    takeoffs. Moving 360 to the middle of crate 2's top (2 u inside its NW corner now) passed as often but needed 3 to 4 takeoffs (limit 4), so it was left alone.
    # 2. the ramp ledge, 430 -> 431 -> 429: 431 sits at the foot of the ledge (25 u from it): a bot reaches a node within 24 u, so the jump started at once, with no run-up and
    #    the heading of the node before it (from 325 it was north); 429 sat 24 u from where the bots land (a landing 30 u away set off a hop chain around the node).
    #    New node R (850, 2368) 44 u up the ramp from 431, on the line to 429: the way up is 430 -> R -> 429 (jump + crouch-jump, flag 1 | 4: the ledge is 42 to 46 u at the
    #    takeoff, more than a standing jump clears). The jump 431 -> 429 is removed, so no route starts the jump at the foot; 431 stays (a bot dropped into the pit finds it as
    #    its nearest node and walks out up the ramp, 431 -> 430, and every walk link into it stays, so it keeps its place in the foot-only components). 429 moves to the middle
    #    of the landing area, on the line to 427.
    R = p.add_node((850, 2368, 1), like=431)
    p.move_node(429, (722, 2366, 32))
    p.refresh_distances({429})
    p.unlink(431, 429)
    p.link(430, R)
    p.link(R, 430)
    p.link(R, 429, 1 | 4)
    # 3. the 36 x 36 crate, 172 -> 461: a west lane (y 2790, between the pillars) and a south run-up (x -1772, up the channel from 171)
    W = p.add_node((-1990, 2790, 68), like=172)
    J = p.add_node((-1850, 2790, 68), like=172)
    S = p.add_node((-1772, 2690, 68), like=172)
    p.move_node(461, (-1774, 2785, 121))
    p.refresh_distances({461})
    p.unlink(172, 461)
    for a, b in ((173, W), (175, W), (176, W), (W, 173), (W, 175), (W, 176), (W, J), (J, W), (171, S), (S, 171)):
        p.link(a, b)
    p.link(J, 461, 1)
    p.link(S, 461, 1)


def main():
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    data = open(sys.argv[1], "rb").read()
    if hashlib.sha256(data).hexdigest() != ORIG_SHA256:
        raise SystemExit("the input is not the original de_dust2_cz.pwf (sha256 differs)")
    p = Pwf(data)
    edits(p)
    out = p.pack()
    open(sys.argv[2], "wb").write(out)
    print("nodes %d -> %d, sha256 %s" % (struct.unpack_from("<i", data, 12)[0], len(p.nodes), hashlib.sha256(out).hexdigest()))


if __name__ == "__main__":
    main()
