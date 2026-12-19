"""Generate content/tactical-force-src/maps/tf_killcamtest.map (P15ca.18.4): a lit room to watch what a killcam shows of the map's moving parts.

Plan view (x east, y north), a 1152 x 1152 room, 192 u high:

     y+  [ door slab (tf_door) at x 188..228, y 10..170, slides north 160 u when used ]
     0   [K] killer ... [H] victim ... | wall of two wooden crates at y -170..-95 and -85..-10 (tf_crate_a, tf_crate_b)
     y-

The killer stands at x -312, the victim 200 u in front of him, the crates and the door 400 u in front of the killer, so the replay sees all three.
`tf_test_killcam scene <ent>` places the bot and the human from any brush entity.
Our own content: generated textures only, no third-party assets. Test map: never shipped in the real game (tf_ prefix).

Usage: python gen_killcamtest_map.py [--out PATH] [--check]
Exit: 0 ok, 1 differs (--check), 2 generation failed.
"""
from __future__ import annotations

import argparse
import io
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mapgen import Entity, MapGenError, box, write_map  # noqa: E402

MAP_NAME = "tf_killcamtest"
DEFAULT_OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                           "content", "tactical-force-src", "maps", MAP_NAME + ".map")
HALF = 576
HEIGHT = 192
WALL = 32
STAND = 36


def world_brushes():
    t_floor, t_wall, t_ceil = "tf_dev_tiles", "tf_dev_bricks", "tf_dev_plate"
    return [
        box((-HALF - WALL, -HALF - WALL, -WALL), (HALF + WALL, HALF + WALL, 0), t_floor),
        box((-HALF - WALL, -HALF - WALL, HEIGHT), (HALF + WALL, HALF + WALL, HEIGHT + WALL), t_ceil),
        box((-HALF - WALL, -HALF - WALL, 0), (-HALF, HALF + WALL, HEIGHT), t_wall),
        box((HALF, -HALF - WALL, 0), (HALF + WALL, HALF + WALL, HEIGHT), t_wall),
        box((-HALF, -HALF - WALL, 0), (HALF, -HALF, HEIGHT), t_wall),
        box((-HALF, HALF, 0), (HALF, HALF + WALL, HEIGHT), t_wall),
    ]


def generate():
    ents = [Entity("worldspawn", {"mapversion": "220", "skyname": "tf_sky", "message": "Tactical Force killcam test",
                                  "sounds": "0", "MaxRange": "8192"}, world_brushes())]
    # spawns along the north and south walls: a respawn telefrags players within 128 u of its spawn point, the staged scene (y -48) is 470 u away
    for x in range(-300, 301, 100):
        ents.append(Entity("info_player_deathmatch", {"origin": "%d %d %d" % (x, -500, STAND), "angles": "0 90 0"}))
        ents.append(Entity("info_player_deathmatch", {"origin": "%d %d %d" % (x, 500, STAND), "angles": "0 270 0"}))
    ents.append(Entity("info_player_start", {"origin": "%d %d %d" % (-300, 500, STAND), "angles": "0 270 0"}))
    for x in (-400, -100, 200, 450):
        for y in (-300, 0, 300):
            ents.append(Entity("light", {"origin": "%d %d %d" % (x, y, HEIGHT - 24), "_light": "255 240 215 450"}))
    ents.append(Entity("env_cubemap", {"origin": "0 0 64", "cubemapsize": "256"}))
    # the door slab slides north (angle 90) by its own width; it stays open until used again
    ents.append(Entity("func_door", {"targetname": "tf_door", "angle": "90", "speed": "90", "lip": "0", "wait": "-1",
                                     "movesnd": "7", "stopsnd": "5"},
                       [box((188, 10, 0), (228, 170, 112), "tf_dev_plate")]))
    ents.append(Entity("func_breakable", {"targetname": "tf_crate_a", "health": "20", "material": "1"},
                       [box((176, -170, 0), (240, -95, 110), "tf_dev_crate")]))
    ents.append(Entity("func_breakable", {"targetname": "tf_crate_b", "health": "20", "material": "1"},
                       [box((176, -85, 0), (240, -10, 110), "tf_dev_crate")]))
    return ents


def render() -> str:
    buf = io.StringIO(newline="\n")
    write_map(generate(), buf)
    return buf.getvalue().replace("gen_lighttest_map.py", "gen_killcamtest_map.py", 1)


def main(argv) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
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
