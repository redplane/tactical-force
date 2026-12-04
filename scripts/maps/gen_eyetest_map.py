"""Generate content/tactical-force-src/maps/tf_eyetest.map (P15z design D14): the map for the eye height evidence.

One lit room with a func_water pool (a shallow end 40 deep for wading, a deep end 128 deep for treading water), a func_ladder to a 128-high
ledge (fall off it for the falling height), a 36-high vent (duck-jump), stairs, 1 info_player_start and 4 info_player_deathmatch.

Usage: python gen_eyetest_map.py [--out PATH] [--check]
Exit: 0 ok, 1 differs (--check), 2 MapGenError.
"""
from __future__ import annotations

import argparse
import io
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mapgen import Entity, MapGenError, box, write_map  # noqa: E402

DEFAULT_OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                           "content", "tactical-force-src", "maps", "tf_eyetest.map")

SHALLOW_DEPTH = 40
DEEP_DEPTH = 128
VENT_HEIGHT = 36
LEDGE_HEIGHT = 128
CEILING = 384


def generate() -> list[Entity]:
    floor = "tf_dev_concrete"
    tiles = "tf_dev_tiles"
    wall = "tf_dev_plate"
    world = [
        # the floor around the pool (the pool is x 0..512, y -256..256)
        box((-768, -512, -200), (0, 512, 0), floor),
        box((0, -512, -200), (768, -256, 0), tiles),
        box((0, 256, -200), (768, 512, 0), tiles),
        box((512, -256, -200), (768, 256, 0), tiles),
        # the pool: the shallow end (x 0..256) 40 deep, the deep end (x 256..512) 128 deep
        box((0, -256, -200), (256, 256, -SHALLOW_DEPTH), tiles),
        box((256, -256, -200), (512, 256, -DEEP_DEPTH), tiles),
        # the room walls and the ceiling
        box((-800, -544, -200), (-768, 544, CEILING + 32), wall),
        box((768, -544, -200), (800, 544, CEILING + 32), wall),
        box((-768, -544, -200), (768, -512, CEILING + 32), wall),
        box((-768, 512, -200), (768, 544, CEILING + 32), wall),
        box((-768, -512, CEILING), (768, 512, CEILING + 32), floor),
        # the 128-high ledge in the north-west corner, climbed by the ladder
        box((-768, 384, 0), (-640, 512, LEDGE_HEIGHT), "tf_dev_bricks"),
        # the vent: a 36-high tunnel (walls and a slab on top) west of the pool; walk in crouched
        box((-480, -232, 0), (-256, -200, VENT_HEIGHT + 60), wall),
        box((-480, 200, 0), (-256, 232, VENT_HEIGHT + 60), wall),
        box((-480, -200, VENT_HEIGHT), (-256, 200, VENT_HEIGHT + 60), wall),
    ]
    # eight stairs of 16 units in the south-east strip (a 128-high top)
    for i in range(8):
        world.append(box((584 + 22 * i, -488, 0), (606 + 22 * i, -288, 16 * (i + 1)), "tf_dev_bricks"))

    ents: list[Entity] = [Entity("worldspawn", {
        "mapversion": "220", "skyname": "tf_sky", "message": "Tactical Force eye height test",
        "sounds": "0", "MaxRange": "8192",
    }, world)]
    ents += [
        Entity("info_player_start", {"origin": "-600 0 36", "angles": "0 0 0"}),
        Entity("info_player_deathmatch", {"origin": "-600 -120 36", "angles": "0 0 0"}),
        Entity("info_player_deathmatch", {"origin": "-600 120 36", "angles": "0 0 0"}),
        Entity("info_player_deathmatch", {"origin": "-520 -300 36", "angles": "0 0 0"}),
        Entity("info_player_deathmatch", {"origin": "-520 300 36", "angles": "0 0 0"}),
    ]
    for x in (-400, 0, 400):
        for y in (-300, 300):
            ents.append(Entity("light", {"origin": "%d %d 330" % (x, y), "_light": "255 245 225 600"}))
    ents.append(Entity("light", {"origin": "0 0 330", "_light": "255 245 225 600"}))
    ents.append(Entity("env_cubemap", {"origin": "-400 0 96", "cubemapsize": "256"}))
    ents.append(Entity("env_cubemap", {"origin": "400 0 96", "cubemapsize": "256"}))
    ents.append(Entity("func_water", {
        "skin": "-3", "rendermode": "2", "renderamt": "120", "speed": "0", "WaveHeight": "0.5",
    }, [
        box((0, -256, -SHALLOW_DEPTH), (256, 256, 0), "tf_dev_water"),
        box((256, -256, -DEEP_DEPTH), (512, 256, 0), "tf_dev_water"),
    ]))
    ents.append(Entity("func_ladder", {}, [
        box((-640, 416, 0), (-624, 480, LEDGE_HEIGHT), "null"),
    ]))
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
