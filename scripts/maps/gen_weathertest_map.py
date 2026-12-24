"""Generate content/tactical-force-src/maps/tf_weather.map (P15ck.5): a map to test where rain and snow fall.

Everything stands on a 64 u grid (the weather's sky-column cells are 64 u), under one sky ceiling at z = 768:

    courtyard   x 0 .. 1024, y 0 .. 1024, open to the sky: the ONLY open-sky area (16 x 16 = 256 cells)
    room        x -640 .. -32, y 0 .. 512, z 0 .. 224, a roof (z 224 .. 768 is solid above it) and a window onto the courtyard
                (the east wall x -32 .. 0 is open at y 192 .. 320, z 64 .. 160)
    tunnel      x 384 .. 640, y -640 .. 0, z 0 .. 112, open to the courtyard at y = 0; solid above it (z 112 .. 768)
    everything else (the north-west block, the south-west and south-east blocks) is solid, full height

The client test tf_weather_columns_test (client/tf_weather_selftest.cpp) uses these coordinates. Our own content: generated textures only, no third-party assets.

Usage: python gen_weathertest_map.py [--out PATH] [--check]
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

MAP_NAME = "tf_weather"
DEFAULT_OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                           "content", "tactical-force-src", "maps", MAP_NAME + ".map")

TOP = 768
COURTYARD = ((0, 0), (1024, 1024))
ROOM_INTERIOR = ((-640, 0, 0), (-32, 512, 224))
TUNNEL_INTERIOR = ((384, -640, 0), (640, 0, 112))
WINDOW = {"y": (192, 320), "z": (64, 160)}


def generate() -> list[Entity]:
    shell = hollow_room((-640, -640, 0), (1024, 1024, TOP), 32,
                        {"floor": "tf_dev_concrete", "ceiling": "sky", "walls": "tf_dev_bricks"})
    ents: list[Entity] = [Entity("worldspawn", {
        "mapversion": "220", "skyname": "tf_sky", "message": "Tactical Force weather test",
        "sounds": "0", "MaxRange": "8192",
    }, shell)]
    world = ents[0].brushes
    # the north-west fill, the roof block over the room, the east wall of the room with its window
    world.append(box((-640, 512, 0), (0, 1024, TOP), "tf_dev_bricks"))
    world.append(box((-640, 0, 224), (0, 512, TOP), "tf_dev_concrete"))
    world.append(box((-32, 0, 0), (0, WINDOW["y"][0], 224), "tf_dev_bricks"))
    world.append(box((-32, WINDOW["y"][1], 0), (0, 512, 224), "tf_dev_bricks"))
    world.append(box((-32, WINDOW["y"][0], 0), (0, WINDOW["y"][1], WINDOW["z"][0]), "tf_dev_bricks"))
    world.append(box((-32, WINDOW["y"][0], WINDOW["z"][1]), (0, WINDOW["y"][1], 224), "tf_dev_bricks"))
    # the south: solid west and east of the tunnel and above it
    world.append(box((-640, -640, 0), (384, 0, TOP), "tf_dev_bricks"))
    world.append(box((640, -640, 0), (1024, 0, TOP), "tf_dev_bricks"))
    world.append(box((384, -640, TUNNEL_INTERIOR[1][2]), (640, 0, TOP), "tf_dev_concrete"))
    # a few props in the courtyard so the weather has something to fall around
    world.append(box((192, 192, 0), (256, 256, 96), "tf_dev_crate"))
    world.append(box((768, 640, 0), (832, 704, 128), "tf_dev_crate"))

    ents += [
        Entity("info_player_start", {"origin": "512 512 36", "angles": "0 180 0"}),
        Entity("info_player_deathmatch", {"origin": "512 512 36", "angles": "0 180 0"}),
        Entity("info_player_deathmatch", {"origin": "-300 256 36", "angles": "0 0 0"}),
        Entity("info_player_deathmatch", {"origin": "512 -300 36", "angles": "0 90 0"}),
        Entity("info_player_deathmatch", {"origin": "800 200 36", "angles": "0 90 0"}),
        Entity("light_environment", {
            "origin": "512 512 640", "angles": "-50 30 0", "pitch": "-50",
            "_light": "255 240 210 300", "_diffuse_light": "120 140 180 60"}),
        Entity("light", {"origin": "-320 256 192", "_light": "255 235 205 400"}),
        Entity("light", {"origin": "-480 256 192", "_light": "255 235 205 300"}),
        Entity("light", {"origin": "512 -200 96", "_light": "255 235 205 300"}),
        Entity("light", {"origin": "512 -500 96", "_light": "255 235 205 300"}),
        Entity("env_cubemap", {"origin": "512 512 96", "cubemapsize": "256"}),
    ]
    return ents


def render() -> str:
    buf = io.StringIO(newline="\n")
    write_map(generate(), buf)
    return buf.getvalue().replace("gen_lighttest_map.py", "gen_weathertest_map.py", 1)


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
