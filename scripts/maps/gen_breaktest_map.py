"""Generate content/tactical-force-src/maps/tf_breaktest.map and tf_breaktest.pwf (P14g): a map to watch NPCs break obstacles.

Plan view (x east, y north, 1 grid square = the corridors are 128 u wide, rooms 256 u):

    detour corridor (about 3.3x longer than the short one)
         +--------------------------------------+
         |                                      |
    [D]--[A]=====[wood crate]=====[trigger]=[B]--[F]      A: NPCs spawn, B: the player starts
     5000hp  |                                   |         the short corridor A - B is blocked by a wooden crate (60 health, a SHORTCUT)
             |                                   |         the long detour A - B is open
            [E]                                 [C]        E: only through an explosive crate (explodemagnitude 60)
      explosive crate                    glass pane (20 health): C is only reachable through it

D is only reachable through a crate of 5000 health (too strong: never shot); F through a trigger-only crate (never shot).
Waypoints: a node every 96 u at most along every route, two-way links, the links through the crates and the glass included.
Our own content: generated textures only, no third-party assets.

Usage: python gen_breaktest_map.py [--out PATH] [--check]     (writes PATH and the .pwf next to it)
Exit: 0 ok, 1 differs (--check), 2 generation failed.
"""
from __future__ import annotations

import argparse
import io
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mapgen  # noqa: E402
import pwfwrite  # noqa: E402
from mapgen import Entity, MapGenError, box, write_map  # noqa: E402

MAP_NAME = "tf_breaktest"
DEFAULT_OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                           "content", "tactical-force-src", "maps", MAP_NAME + ".map")

HEIGHT = 128
WALL = 32
STAND = 36          # a node is 36 u above the floor (tf_nav kStandOffset)
MAX_STEP = 96.0     # the largest distance between two nodes of a route

# open volumes (x1, y1, x2, y2), the floor is z = 0, the ceiling z = HEIGHT
ROOMS = {
    "A": (-640, -128, -384, 128),       # NPCs spawn
    "B": (384, -128, 640, 128),         # the player starts
    "C": (384, -768, 640, -512),        # behind the glass
    "D": (-1024, -128, -768, 128),      # behind the 5000 health crate
    "E": (-640, -512, -384, -256),      # behind the explosive crate
    "F": (768, -128, 1024, 128),        # behind the trigger-only crate
}
CORRIDORS = {
    "short": (-384, -64, 384, 64),
    "detour_left": (-576, 128, -448, 1264),
    "detour_top": (-576, 1136, 576, 1264),
    "detour_right": (448, 128, 576, 1264),
    "to_C": (448, -512, 576, -128),
    "to_E": (-576, -256, -448, -128),
    "to_D": (-768, -64, -640, 64),
    "to_F": (640, -64, 768, 64),
}

# the obstacles: name -> (mins, maxs, keys)
OBSTACLES = {
    "crate_short": ((-24, -64, 0), (24, 64, HEIGHT), {"health": "60", "material": "1"}),                       # wood, the shortcut
    "glass": ((448, -480, 0), (576, -472, HEIGHT), {"health": "20", "material": "0"}),                       # glass, the only way to C
    "crate_explosive": ((-576, -240, 0), (-448, -216, HEIGHT), {"health": "40", "material": "1", "explodemagnitude": "60"}),
    "crate_trigger": ((652, -64, 0), (672, 64, HEIGHT), {"health": "50", "material": "1", "spawnflags": "1"}),   # trigger-only
    "crate_strong": ((-672, -64, 0), (-652, 64, HEIGHT), {"health": "5000", "material": "1"}),               # too strong
}
TEXTURES = {"crate_short": "tf_dev_crate", "glass": "tf_dev_chrome", "crate_explosive": "tf_dev_crate",
            "crate_trigger": "tf_dev_crate", "crate_strong": "tf_dev_plate"}

# player and NPC spawns (origin of a player hull: 36 u above the floor)
PLAYER_START = (580, 0, STAND)
NPC_SPAWNS = ((-570, 40, STAND), (-570, -40, STAND))

# routes of waypoints (polylines; a node is added every MAX_STEP at the most)
ROUTES = (
    ((-512, 0), (512, 0)),                                         # A - B through the short corridor and the wooden crate
    ((-512, 0), (-512, 1200), (512, 1200), (512, 0)),              # the long detour
    ((512, 0), (512, -700)),                                       # B - C through the glass
    ((-512, 0), (-512, -448)),                                     # A - E through the explosive crate
    ((-512, 0), (-896, 0)),                                        # A - D through the 5000 health crate
    ((512, 0), (896, 0)),                                          # B - F through the trigger-only crate
)

LIGHTS = ((-512, 0), (512, 0), (-200, 0), (200, 0), (-512, 600), (0, 1200), (512, 600), (512, -300), (512, -640),
          (-512, -180), (-512, -400), (-896, 0), (896, 0), (-710, 0), (710, 0))


def _open_rects() -> list[tuple[int, int, int, int]]:
    return list(ROOMS.values()) + list(CORRIDORS.values())


def _inside(rects, x: float, y: float) -> bool:
    return any(x1 < x < x2 and y1 < y < y2 for x1, y1, x2, y2 in rects)


def world_brushes() -> list[list[mapgen.Face]]:
    """Floor, ceiling and wall brushes: the grid of all rectangle edges, merged along x, solid where nothing is open."""
    rects = _open_rects()
    xs = sorted({r[0] for r in rects} | {r[2] for r in rects})
    ys = sorted({r[1] for r in rects} | {r[3] for r in rects})
    xs = [xs[0] - WALL] + xs + [xs[-1] + WALL]
    ys = [ys[0] - WALL] + ys + [ys[-1] + WALL]
    floor_t, ceil_t, wall_t = "tf_dev_tiles", "sky", "tf_dev_bricks"
    brushes: list[list[mapgen.Face]] = []
    for j in range(len(ys) - 1):
        i = 0
        while i < len(xs) - 1:
            is_open = _inside(rects, (xs[i] + xs[i + 1]) / 2.0, (ys[j] + ys[j + 1]) / 2.0)
            k = i
            while k + 1 < len(xs) - 1 and _inside(rects, (xs[k + 1] + xs[k + 2]) / 2.0, (ys[j] + ys[j + 1]) / 2.0) == is_open:
                k += 1
            x1, x2, y1, y2 = xs[i], xs[k + 1], ys[j], ys[j + 1]
            if is_open:
                brushes.append(box((x1, y1, -WALL), (x2, y2, 0), floor_t))
                brushes.append(box((x1, y1, HEIGHT), (x2, y2, HEIGHT + WALL), ceil_t))
            else:
                brushes.append(box((x1, y1, -WALL), (x2, y2, HEIGHT + WALL), wall_t))
            i = k + 1
    return brushes


def generate() -> list[Entity]:
    ents: list[Entity] = [Entity("worldspawn", {
        "mapversion": "220", "skyname": "tf_sky", "message": "Tactical Force break test",
        "sounds": "0", "MaxRange": "8192",
    }, world_brushes())]
    ents.append(Entity("info_player_start", {"origin": "%d %d %d" % PLAYER_START, "angles": "0 180 0"}))
    for origin in NPC_SPAWNS:
        ents.append(Entity("info_player_deathmatch", {"origin": "%d %d %d" % origin, "angles": "0 0 0"}))
    ents.append(Entity("light_environment", {
        "origin": "0 0 100", "angles": "-50 30 0", "pitch": "-50",
        "_light": "255 240 210 200", "_diffuse_light": "120 140 180 40"}))
    for x, y in LIGHTS:
        ents.append(Entity("light", {"origin": "%d %d %d" % (x, y, HEIGHT - 28), "_light": "255 225 190 400"}))
    ents.append(Entity("env_cubemap", {"origin": "0 0 64", "cubemapsize": "256"}))
    for name, (mins, maxs, keys) in OBSTACLES.items():
        k = {"targetname": "tf_" + name}
        k.update(keys)
        ents.append(Entity("func_breakable", k, [box(mins, maxs, TEXTURES[name])]))
    return ents


def _polyline_nodes(points) -> list[tuple[float, float]]:
    out: list[tuple[float, float]] = []
    for (x1, y1), (x2, y2) in zip(points, points[1:]):
        length = math.hypot(x2 - x1, y2 - y1)
        steps = max(1, int(math.ceil(length / MAX_STEP)))
        for s in range(0 if not out else 1, steps + 1):
            t = s / steps
            out.append((round(x1 + (x2 - x1) * t, 1), round(y1 + (y2 - y1) * t, 1)))
    return out


def waypoints() -> list[pwfwrite.Node]:
    index: dict[tuple[float, float], int] = {}
    nodes: list[pwfwrite.Node] = []

    def node_for(p: tuple[float, float]) -> int:
        if p not in index:
            index[p] = len(nodes)
            nodes.append(pwfwrite.Node(origin=(p[0], p[1], float(STAND))))
        return index[p]

    def connect(a: int, b: int) -> None:
        if any(l.to == b for l in nodes[a].links):
            return
        d = int(round(math.dist(nodes[a].origin, nodes[b].origin)))
        nodes[a].links.append(pwfwrite.Link(to=b, distance=d))

    for route in ROUTES:
        ids = [node_for(p) for p in _polyline_nodes(route)]
        for a, b in zip(ids, ids[1:]):
            connect(a, b)
            connect(b, a)
    return nodes


def render() -> str:
    buf = io.StringIO(newline="\n")
    write_map(generate(), buf)
    return buf.getvalue().replace("gen_lighttest_map.py", "gen_breaktest_map.py", 1)


def render_pwf() -> bytes:
    return pwfwrite.pack(MAP_NAME, "Tactical Force P14g", waypoints())


def pwf_path(map_path: str) -> str:
    return os.path.splitext(map_path)[0] + ".pwf"


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", default=DEFAULT_OUT)
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args(argv)
    try:
        text = render()
        pwf = render_pwf()
    except (MapGenError, pwfwrite.PwfError) as exc:
        print("map generation failed: %s" % exc, file=sys.stderr)
        return 2
    out = os.path.normpath(args.out)
    out_pwf = pwf_path(out)
    if args.check:
        try:
            with open(out, "r", newline="") as fp:
                current = fp.read()
            with open(out_pwf, "rb") as fp:
                current_pwf = fp.read()
        except OSError:
            current, current_pwf = None, None
        # compare ignoring CRLF/LF differences from git autocrlf
        if current is None or current.replace("\r\n", "\n") != text or current_pwf != pwf:
            print("%s or %s differs from the generator output" % (out, out_pwf), file=sys.stderr)
            return 1
        print("%s and %s are up to date" % (out, out_pwf))
        return 0
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w", newline="\n") as fp:
        fp.write(text)
    with open(out_pwf, "wb") as fp:
        fp.write(pwf)
    print("wrote %s and %s (%d nodes)" % (out, out_pwf, len(waypoints())))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
