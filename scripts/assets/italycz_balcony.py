#!/usr/bin/env python
r"""italycz_balcony.py - edits the SyPB waypoint file cs_italy_cz.pwf so zombie bots (and any bot) climb to the west balcony of cs_italy_cz (plan: italy-balcony-waypoints, 2026-12-25).

Usage: python -I scripts\assets\italycz_balcony.py <original.pwf> <patched.pwf>
The original must be the unmodified SyPB_Waypoint file (SHA-256 ORIG_SHA256); the output is the file whose SHA-256 scripts\assets\cz-maps.tsv pins.
Format: "PODWAY!" version 7, 80 byte header (node count at +12), 204 byte records (tf_nav_pwf.cpp / SyPB Path):
  +0 index, +4 flags, +8 origin xyz, +20 radius, +24 camp 16 bytes, +40 int16 link[8], +56 uint16 linkflags[8], +72 vec3 velocity[8], +168 int32 distance[8], +200 vis 4 bytes.
Link flag 1 = jump, 4 = crouch-jump (always with 1). The output is deterministic. The .pwf is third-party data (Apache-2.0, SyPB_Waypoint) and is never committed.
"""
import hashlib, math, struct, sys

ORIG_SHA256 = "2916c9607a1a55c777c6a0bdc2d331719ed57e457e77230acea61f2f074f35ae"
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
    """the route onto the balcony (floors measured in the BSP: street 0, a kerb 8 u east of the barrel, the barrel 69 with a bevel from 48, the facade moulding 110, the balcony deck 160
    behind a 32 u railing); node origin z = floor + 36"""
    assert len(p.nodes) == 481
    H = 36
    kerb = p.add_node((-846, 850, 8 + H), like=262)
    barrel = p.add_node((-884, 848, 69 + H), like=262)
    mould = p.add_node((-858, 838, 110 + H), like=262)     # hull centre 16 u off the facade (the moulding is 4 u deep): a node in the wall line, reached by standing on the moulding
    strip = p.add_node((-840, 838, 160 + H), like=262)     # the deck's north lip between the facade and the railing
    deck_n = p.add_node((-840, 800, 160 + H), like=262)
    deck_nw = p.add_node((-1084, 796, 160 + H), like=262)
    deck_w = p.add_node((-1084, 712, 160 + H), like=262)
    deck_c = p.add_node((-900, 712, 160 + H), like=262)
    deck_e = p.add_node((-648, 712, 160 + H), like=262)
    lip_w = p.add_node((-1128, 712, 160 + H), like=262)    # the lip outside the west railing
    both = lambda a, b: (p.link(a, b), p.link(b, a))
    for street in (261, 262, 287):
        both(kerb, street)
    p.link(kerb, barrel, 1 | 4)      # up 61: a crouch-jump onto the barrel's rim (a bevel from 48 u), then up its top
    p.link(barrel, kerb)
    p.link(barrel, mould, 1)         # up 41 along the facade
    p.link(mould, barrel)
    p.link(mould, strip, 1 | 4)      # up 50: a crouch-jump to the deck lip
    p.link(strip, mould)
    p.link(strip, deck_n, 1)         # over the railing (32 u; the railing's 4 u wide cap is a poor landing: the bots take the jump from the lip in one go)
    p.link(deck_n, strip, 1)
    p.link(mould, kerb)
    p.link(strip, kerb)              # the drops to the street
    for a, b in ((deck_n, deck_c), (deck_c, deck_e), (deck_c, deck_w), (deck_w, deck_nw), (deck_nw, deck_n), (deck_e, 401)):
        both(a, b)
    p.link(deck_w, lip_w, 1)
    p.link(lip_w, deck_w, 1)
    # node 283 (-486, 182, 59): a camp node with no way out (282 -> 283 only); the link back
    p.link(283, 282)


def patch(data):
    """the patched file bytes for the original file bytes (SystemExit when the input is not the original)"""
    if hashlib.sha256(data).hexdigest() != ORIG_SHA256:
        raise SystemExit("the input is not the original cs_italy_cz.pwf (sha256 differs)")
    p = Pwf(data)
    edits(p)
    return p.pack()


def main():
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    data = open(sys.argv[1], "rb").read()
    out = patch(data)
    open(sys.argv[2], "wb").write(out)
    print("nodes %d -> %d, sha256 %s" % (struct.unpack_from("<i", data, 12)[0], struct.unpack_from("<i", out, 12)[0], hashlib.sha256(out).hexdigest()))


if __name__ == "__main__":
    main()
