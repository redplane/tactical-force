"""Generate content/tactical-force-src/maps/tf_flashtest.map (P15ag): a hall of nine parallel lanes to test the flashbang.

Each lane is a line along +x at its own y. The blast point is B = ( 0, Y, 64 ) and the player's eye stands on the same line, at x = dx (2 m = 78.74 u for the wall lanes).
What stands between them differs per lane (a full-height slab, 128 u wide, so the line cannot go round it):

    lane 0  y =    0   nothing (the open lane: 0 / 4 / 9 m checks)
    lane 1  y =  160   a concrete wall  8 u thick   ( x 20 .. 28 )
    lane 2  y =  320   a concrete wall 16 u thick   ( x 20 .. 36 )
    lane 3  y =  480   a concrete wall 32 u thick   ( x 20 .. 52 )
    lane 4  y =  640   a concrete wall 48 u thick   ( x 20 .. 68 )  (more than 1 m of effect cap: everything is 0)
    lane 5  y =  800   a func_breakable glass pane, 4 u, render mode texture            ( x 20 .. 24 )
    lane 6  y =  960   a WORLD brush textured tf_dev_glass (material "glass" by tf_dev.mat), 4 u ( x 20 .. 24 )
    lane 7  y = 1120   a solid func_wall (render mode normal), 8 u                       ( x 20 .. 28 )
    lane 8  y = 1280   glass 4 u ( x 20 .. 24 ) then a concrete wall 8 u ( x 40 .. 48 )

A prop (a crate or a pillar) stands behind the blast point on every lane (x = -200) so the frozen frame of the afterimage is easy to tell from the live view.
The server test tf_test_flashbang (server/game.cpp) uses these coordinates. Our own content: generated textures only, no third-party assets.

Usage: python gen_flashtest_map.py [--out PATH] [--check]
Exit: 0 ok, 1 differs (--check), 2 MapGenError.
"""
from __future__ import annotations

import argparse
import io
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mapgen  # noqa: E402
from mapgen import Entity, MapGenError, box, hollow_room, write_map  # noqa: E402

MAP_NAME = "tf_flashtest"
DEFAULT_OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                           "content", "tactical-force-src", "maps", MAP_NAME + ".map")

LANE_Y = (0, 160, 320, 480, 640, 800, 960, 1120, 1280)
LANE_HALF_WIDTH = 64
HEIGHT = 256
BLAST_Z = 64
EYE_DX = 78.74  # 2 m
PROP_X = -200
PROP_TEXTURES = ("tf_dev_crate", "tf_dev_plate", "tf_dev_tiles", "tf_dev_bricks", "tf_dev_crate", "tf_dev_plate", "tf_dev_tiles", "tf_dev_bricks", "tf_dev_crate")


def slab(x1: int, x2: int, y: int, texture: str):
    return box((x1, y - LANE_HALF_WIDTH, 0), (x2, y + LANE_HALF_WIDTH, HEIGHT), texture)


def generate() -> list[Entity]:
    room = hollow_room((-512, -256, 0), (640, 1536, HEIGHT), 32,
                       {"floor": "tf_dev_concrete", "ceiling": "sky", "walls": "tf_dev_bricks"})
    ents: list[Entity] = [Entity("worldspawn", {
        "mapversion": "220", "skyname": "tf_sky", "message": "Tactical Force flashbang test",
        "sounds": "0", "MaxRange": "8192",
    }, room)]
    world = ents[0].brushes
    # lanes 1..4: concrete walls of 8 / 16 / 32 / 48 u
    for lane, thickness in ((1, 8), (2, 16), (3, 32), (4, 48)):
        world.append(slab(20, 20 + thickness, LANE_Y[lane], "tf_dev_concrete"))
    # lane 6: a world brush with the glass texture (material glass)
    world.append(slab(20, 24, LANE_Y[6], "tf_dev_glass"))
    # lane 8: the glass pane is a func_breakable (below), the wall behind it a world brush
    world.append(slab(40, 48, LANE_Y[8], "tf_dev_concrete"))
    # props behind the blast point
    for lane, y in enumerate(LANE_Y):
        world.append(box((PROP_X, y - 24, 0), (PROP_X + 48, y + 24, 112), PROP_TEXTURES[lane]))
    # lane 5 and 8: a glass func_breakable, render mode texture; 100000 health so a flash never breaks it
    for lane in (5, 8):
        ents.append(Entity("func_breakable", {
            "targetname": "tf_flash_glass_%d" % lane, "health": "100000", "material": "0",
            "rendermode": "2", "renderamt": "110",
        }, [slab(20, 24, LANE_Y[lane], "tf_dev_glass")]))
    # lane 7: a solid func_wall (render mode normal)
    ents.append(Entity("func_wall", {"targetname": "tf_flash_wall_7"}, [slab(20, 28, LANE_Y[7], "tf_dev_plate")]))

    ents += [
        Entity("info_player_start", {"origin": "-100 0 36", "angles": "0 0 0"}),
        Entity("info_player_deathmatch", {"origin": "-420 80 36", "angles": "0 0 0"}),
        Entity("info_player_deathmatch", {"origin": "-420 240 36", "angles": "0 0 0"}),
        Entity("info_player_deathmatch", {"origin": "-420 400 36", "angles": "0 0 0"}),
        Entity("info_player_deathmatch", {"origin": "-420 560 36", "angles": "0 0 0"}),
        Entity("light_environment", {
            "origin": "-256 0 192", "angles": "-50 30 0", "pitch": "-50",
            "_light": "255 240 210 300", "_diffuse_light": "120 140 180 60"}),
    ]
    for y in LANE_Y:
        ents.append(Entity("light", {"origin": "-40 %d 224" % y, "_light": "255 235 205 450"}))
    ents.append(Entity("env_cubemap", {"origin": "0 640 96", "cubemapsize": "256"}))
    return ents


def render() -> str:
    buf = io.StringIO(newline="\n")
    write_map(generate(), buf)
    return buf.getvalue().replace("gen_lighttest_map.py", "gen_flashtest_map.py", 1)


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
