"""Generate content/tactical-force-src/maps/tf_grenadetest.map (P15ac, design 5.4): the map for the player grenade evidence.

A lit flat hall 2600 x 700 units with a floor stripe every 5 m (197 u) to 60 m (alternating floor textures), an end wall, a wall at 45 degrees (a glancing
bounce), 8 stairs and a 64 high ledge, one armoury_entity item 15 (the M61), 2 info_player_start-style spawns (info_player_start + 4 info_player_deathmatch).

Usage: python gen_grenadetest_map.py [--out PATH] [--check]
Exit: 0 ok, 1 differs (--check), 2 MapGenError.
"""
from __future__ import annotations

import argparse
import io
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mapgen import Entity, Face, MapGenError, box, write_map  # noqa: E402

DEFAULT_OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                           "content", "tactical-force-src", "maps", "tf_grenadetest.map")

HALL_LENGTH = 2600
HALL_HALF_WIDTH = 350
CEILING = 704
STRIPE = 197          # 5 m = 196.85 u, rounded to whole units
LEDGE_HEIGHT = 64
STEPS = 8


def wedge(a, b, c, z1, z2, texture):
    """A triangular prism over the triangle a, b, c (x, y), clockwise seen from above, from z1 to z2."""
    pts = [a, b, c]
    sc = (0.5, 0.5)
    ux = (1.0, 0.0, 0.0, 0.0)
    uy = (0.0, 1.0, 0.0, 0.0)
    vz = (0.0, 0.0, -1.0, 0.0)
    vy = (0.0, -1.0, 0.0, 0.0)
    faces = []
    for i in range(3):
        p, q = pts[i], pts[(i + 1) % 3]
        faces.append(Face((p[0], p[1], z2), (p[0], p[1], z1), (q[0], q[1], z2), texture, uy if abs(q[1] - p[1]) >= abs(q[0] - p[0]) else ux, vz, 0.0, sc))
    faces.append(Face((a[0], a[1], z2), (b[0], b[1], z2), (c[0], c[1], z2), texture, ux, vy, 0.0, sc))
    faces.append(Face((a[0], a[1], z1), (c[0], c[1], z1), (b[0], b[1], z1), texture, ux, vy, 0.0, sc))
    return faces


def generate() -> list[Entity]:
    floor = "tf_dev_concrete"
    tiles = "tf_dev_tiles"
    wall = "tf_dev_plate"
    world = []
    x = 0
    k = 0
    while x < HALL_LENGTH:
        x2 = min(x + STRIPE, HALL_LENGTH)
        world.append(box((x, -HALL_HALF_WIDTH, -200), (x2, HALL_HALF_WIDTH, 0), floor if k % 2 == 0 else tiles))
        x = x2
        k += 1
    world += [
        box((-32, -HALL_HALF_WIDTH - 32, -200), (0, HALL_HALF_WIDTH + 32, CEILING + 32), wall),
        box((HALL_LENGTH, -HALL_HALF_WIDTH - 32, -200), (HALL_LENGTH + 32, HALL_HALF_WIDTH + 32, CEILING + 32), wall),
        box((-32, -HALL_HALF_WIDTH - 32, -200), (HALL_LENGTH + 32, -HALL_HALF_WIDTH, CEILING + 32), wall),
        box((-32, HALL_HALF_WIDTH, -200), (HALL_LENGTH + 32, HALL_HALF_WIDTH + 32, CEILING + 32), wall),
        box((0, -HALL_HALF_WIDTH, CEILING), (HALL_LENGTH, HALL_HALF_WIDTH, CEILING + 32), floor),
        # a 64 high ledge on the north side
        box((900, 150, 0), (1100, HALL_HALF_WIDTH, LEDGE_HEIGHT), "tf_dev_bricks"),
    ]
    # eight stairs of 16 units on the north side near the start
    for i in range(STEPS):
        world.append(box((600 + 22 * i, 150, 0), (622 + 22 * i, HALL_HALF_WIDTH, 16 * (i + 1)), "tf_dev_bricks"))
    # a wall at 45 degrees in the south corner of the far end: the glancing bounce
    world.append(wedge((2000, -HALL_HALF_WIDTH), (2000, 0), (2350, -HALL_HALF_WIDTH), 0, CEILING, wall))

    ents: list[Entity] = [Entity("worldspawn", {
        "mapversion": "220", "skyname": "tf_sky", "message": "Tactical Force player grenade test",
        "sounds": "0", "MaxRange": "8192",
    }, world)]
    ents += [
        Entity("info_player_start", {"origin": "60 0 36", "angles": "0 0 0"}),
        Entity("info_player_deathmatch", {"origin": "60 -120 36", "angles": "0 0 0"}),
        Entity("info_player_deathmatch", {"origin": "60 120 36", "angles": "0 0 0"}),
        Entity("info_player_deathmatch", {"origin": "140 -250 36", "angles": "0 0 0"}),
        Entity("info_player_deathmatch", {"origin": "140 250 36", "angles": "0 0 0"}),
        Entity("armoury_entity", {"origin": "200 0 16", "item": "15"}),
    ]
    for lx in range(200, HALL_LENGTH, 400):
        for ly in (-200, 200):
            ents.append(Entity("light", {"origin": "%d %d 600" % (lx, ly), "_light": "255 245 225 600"}))
    ents.append(Entity("env_cubemap", {"origin": "400 0 96", "cubemapsize": "256"}))
    ents.append(Entity("env_cubemap", {"origin": "1600 0 96", "cubemapsize": "256"}))
    return ents


def render() -> str:
    buf = io.StringIO(newline="\n")
    write_map(generate(), buf)
    return buf.getvalue()


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--out", default=DEFAULT_OUT)
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args(argv)
    try:
        text = render()
    except MapGenError as exc:
        print("map generation failed: %s" % exc, file=sys.stderr)
        return 2
    out = os.path.normpath(args.out)
    if args.check:
        try:
            with open(out, "r", newline="") as fp:
                current = fp.read()
        except OSError:
            current = None
        # compare ignoring CRLF/LF differences from git autocrlf
        if current is None or current.replace("\r\n", "\n") != text:
            print("%s differs from the generator output" % out, file=sys.stderr)
            return 1
        print("%s is up to date" % out)
        return 0
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w", newline="\n") as fp:
        fp.write(text)
    print("wrote %s" % out)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
