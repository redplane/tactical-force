"""Generate content/tactical-force-src/maps/tf_lighttest.map (P5 design section 7.3).

Usage: python gen_lighttest_map.py [--out PATH] [--check]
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
                           "content", "tactical-force-src", "maps", "tf_lighttest.map")

CRATE_CENTRES = {
    "C1": (-640, -64, 16), "C2": (-576, 48, 16), "C3": (-512, -16, 16),
    "C4": (768, -256, 16), "C5": (768, -256, 48), "C6": (772, -252, 80),
}


def _physbox(centre: tuple[int, int, int]) -> Entity:
    cx, cy, cz = centre
    crate = box((cx - 16, cy - 16, cz - 16), (cx + 16, cy + 16, cz + 16), "tf_dev_crate")
    origin = box((cx - 4, cy - 4, cz - 4), (cx + 4, cy + 4, cz + 4), "origin")
    return Entity("func_physbox", {
        "spawnflags": "512", "material": "1", "density": "500", "health": "25", "angles": "0 0 0",
    }, [crate, origin])


def generate(spot_pitch: int = 35) -> list[Entity]:
    walls_court = "tf_dev_bricks"
    walls_hall = "tf_dev_plate"
    world_brushes = [
        box((-1056, -544, -32), (0, 544, 0), "tf_dev_concrete"),
        box((0, -544, -32), (1056, 544, 0), "tf_dev_tiles"),
        box((640, -64, 0), (896, 64, 2), "tf_dev_chrome"),
        box((1008, -160, 24), (1024, 160, 232), "tf_dev_chrome"),
        box((-1056, -544, 0), (-1024, 544, 384), walls_court),
        box((-1024, 512, 0), (0, 544, 384), walls_court),
        box((-1024, -544, 0), (0, -512, 384), walls_court),
        box((1024, -544, 0), (1056, 544, 384), walls_hall),
        box((0, 512, 0), (1024, 544, 384), walls_hall),
        box((0, -544, 0), (1024, -512, 384), walls_hall),
        box((-16, -512, 0), (16, -96, 384),
            {"-x": "tf_dev_bricks", "+x": "tf_dev_plate", "-y": "tf_dev_concrete", "+y": "tf_dev_concrete",
             "-z": "tf_dev_concrete", "+z": "tf_dev_concrete"}),
        box((-16, 96, 0), (16, 512, 384),
            {"-x": "tf_dev_bricks", "+x": "tf_dev_plate", "-y": "tf_dev_concrete", "+y": "tf_dev_concrete",
             "-z": "tf_dev_concrete", "+z": "tf_dev_concrete"}),
        box((-16, -96, 160), (16, 96, 384),
            {"-x": "tf_dev_bricks", "+x": "tf_dev_plate", "-y": "tf_dev_concrete", "+y": "tf_dev_concrete",
             "-z": "tf_dev_concrete", "+z": "tf_dev_concrete"}),
        box((-1056, -544, 384), (0, 544, 416), "sky"),
        box((0, -544, 384), (1056, 544, 416), "tf_dev_concrete"),
    ]
    for px, py in ((-768, 256), (-768, -256), (-384, 256), (-384, -256)):
        world_brushes.append(box((px - 32, py - 32, 0), (px + 32, py + 32, 256), "tf_dev_concrete"))

    ents: list[Entity] = [Entity("worldspawn", {
        "mapversion": "220", "skyname": "tf_sky", "message": "Tactical Force light test",
        "sounds": "0", "MaxRange": "8192",
    }, world_brushes)]

    ents += [
        Entity("info_player_start", {"origin": "-64 0 36", "angles": "0 180 0"}),
        Entity("info_player_deathmatch", {"origin": "896 384 36", "angles": "0 225 0"}),
        Entity("info_player_deathmatch", {"origin": "896 -384 36", "angles": "0 135 0"}),
        Entity("light_environment", {
            "origin": "-512 0 128", "angles": "-50 30 0", "pitch": "-50",
            "_light": "255 240 210 400", "_diffuse_light": "120 140 180 60"}),
        Entity("light", {"origin": "256 256 320", "_light": "255 225 190 500"}),
        Entity("light", {"origin": "256 -256 320", "_light": "255 225 190 500"}),
        Entity("light", {"origin": "768 256 320", "_light": "255 225 190 500"}),
        Entity("light", {"origin": "768 -256 320", "_light": "255 225 190 500"}),
        Entity("env_dynlight", {
            "targetname": "dyn_omni", "origin": "768 0 200", "rendercolor": "255 140 70",
            "renderamt": "700", "brightness": "3.5", "scale": "0", "spawnflags": "0"}),
        Entity("env_dynlight", {
            "targetname": "dyn_spot", "origin": "384 -448 300", "angles": "%d 45 0" % spot_pitch,
            "rendercolor": "255 255 255", "renderamt": "1024", "brightness": "3.0", "scale": "50",
            "rendermode": "1", "spawnflags": "0"}),
        Entity("env_cubemap", {"origin": "-512 0 96", "cubemapsize": "256"}),
        Entity("env_cubemap", {"origin": "512 0 96", "cubemapsize": "256"}),
        Entity("env_cubemap", {"origin": "768 0 48", "cubemapsize": "256"}),
        Entity("weapon_crowbar", {"origin": "-96 64 16"}),
        Entity("weapon_9mmhandgun", {"origin": "-96 -64 16"}),
        Entity("ammo_9mmclip", {"origin": "-96 -96 16"}),
    ]
    for centre in CRATE_CENTRES.values():
        ents.append(_physbox(centre))
    ents.append(Entity("func_button", {
        "target": "dyn_omni", "wait": "1", "sounds": "0", "spawnflags": "1", "angles": "0 0 0"},
        [box((760, 500, 96), (792, 512, 128), "tf_dev_plate")]))
    return ents


def render(spot_pitch: int = 35) -> str:
    buf = io.StringIO(newline="\n")
    write_map(generate(spot_pitch), buf)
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
