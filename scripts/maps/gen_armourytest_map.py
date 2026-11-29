"""Generate content/tactical-force-src/maps/tf_armourytest.map (P12o-B): one lit room with six armoury_entity items in a row.

Items (ReGameDLL ArmouryItemPack numbering), in the order a player walking forward from the start touches them: 20 FAMAS (three times:
take the weapon, take the ammo, refuse at the carry cap), 10 AWP and 11 M3 (refused: the primary slot is full), 25 USP. Quantity is always 1 (P12m).
Our own content: generated textures only, no third-party assets.

Usage: python gen_armourytest_map.py [--out PATH] [--check]
Exit: 0 ok, 1 differs (--check), 2 MapGenError.
"""
from __future__ import annotations

import argparse
import io
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mapgen  # noqa: E402
from mapgen import Entity, MapGenError, hollow_room, write_map  # noqa: E402

DEFAULT_OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                           "content", "tactical-force-src", "maps", "tf_armourytest.map")

# (item, origin): a row along +x in front of the player start (-256 0), 80 units apart
ARMOURY = ((20, "-96 0 16"), (20, "-16 0 16"), (20, "64 0 16"), (10, "144 0 16"), (11, "224 0 16"), (25, "304 0 16"))


def generate() -> list[Entity]:
    room = hollow_room((-512, -384, 0), (512, 384, 256), 32,
                       {"floor": "tf_dev_tiles", "ceiling": "sky", "walls": "tf_dev_bricks"})
    ents: list[Entity] = [Entity("worldspawn", {
        "mapversion": "220", "skyname": "tf_sky", "message": "Tactical Force armoury test",
        "sounds": "0", "MaxRange": "8192",
    }, room)]
    ents += [
        Entity("info_player_start", {"origin": "-256 0 36", "angles": "0 0 0"}),
        Entity("info_player_deathmatch", {"origin": "-256 160 36", "angles": "0 0 0"}),
        Entity("info_player_deathmatch", {"origin": "-256 -160 36", "angles": "0 0 0"}),
        Entity("light_environment", {
            "origin": "-256 0 192", "angles": "-50 30 0", "pitch": "-50",
            "_light": "255 240 210 400", "_diffuse_light": "120 140 180 60"}),
        Entity("light", {"origin": "-128 0 224", "_light": "255 225 190 500"}),
        Entity("light", {"origin": "256 0 224", "_light": "255 225 190 500"}),
        Entity("env_cubemap", {"origin": "0 0 96", "cubemapsize": "256"}),
    ]
    for item, origin in ARMOURY:
        ents.append(Entity("armoury_entity", {"origin": origin, "item": str(item), "count": "1"}))
    return ents


def render() -> str:
    buf = io.StringIO(newline="\n")
    write_map(generate(), buf)
    text = buf.getvalue()
    return text.replace("gen_lighttest_map.py", "gen_armourytest_map.py", 1)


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
