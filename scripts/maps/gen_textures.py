"""Procedural textures for the Tactical Force test maps (P5 design section 5.4). Standard library only.

Usage: python gen_textures.py --recipes DIR --out STAGING_GAME_DIR [--green-up] [--force]
Writes <out>/textures/<name>[ _norm|_gloss|_hmap].tga and <out>/gfx/env/<sky>{rt,bk,lf,ft,up,dn}.tga.
Output is deterministic (seed = crc32(name)).
"""
from __future__ import annotations

import argparse
import json
import math
import os
import random
import re
import struct
import sys
import zlib

PATTERNS = ("flat", "noise", "bricks", "tiles", "plates", "planks")
NAME_RE = re.compile(r"^[a-z0-9_]+$")
MAX_NAME = 15
SKY_SUFFIXES = ("rt", "bk", "lf", "ft", "up", "dn")


class RecipeError(Exception):
    """Invalid recipe."""


# ------------------------------------------------------------------ TGA

def tga_bytes(width: int, height: int, channels: int, rows: list[bytes]) -> bytes:
    """Uncompressed TGA (type 2), top-left origin. rows hold channel-ordered RGB(A) bytes."""
    if channels not in (3, 4):
        raise ValueError("channels must be 3 or 4")
    header = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, width, height,
                         8 * channels, 0x20 | (8 if channels == 4 else 0))
    out = bytearray(header)
    for row in rows:
        for i in range(0, len(row), channels):
            out += bytes((row[i + 2], row[i + 1], row[i])) + (row[i + 3:i + 4] if channels == 4 else b"")
    return bytes(out)


# ------------------------------------------------------------------ noise helpers

def _smooth(t: float) -> float:
    return t * t * (3.0 - 2.0 * t)


def value_noise(size: int, cells: int, rng: random.Random) -> list[list[float]]:
    """Tileable value noise in [0,1]: a cells x cells lattice with wrap-around."""
    lattice = [[rng.random() for _ in range(cells)] for _ in range(cells)]
    out = [[0.0] * size for _ in range(size)]
    step = cells / size
    for y in range(size):
        fy = y * step
        y0 = int(fy)
        ty = _smooth(fy - y0)
        y1 = (y0 + 1) % cells
        for x in range(size):
            fx = x * step
            x0 = int(fx)
            tx = _smooth(fx - x0)
            x1 = (x0 + 1) % cells
            a = lattice[y0][x0] + (lattice[y0][x1] - lattice[y0][x0]) * tx
            b = lattice[y1][x0] + (lattice[y1][x1] - lattice[y1][x0]) * tx
            out[y][x] = a + (b - a) * ty
    return out


def _clamp01(v: float) -> float:
    return 0.0 if v < 0.0 else 1.0 if v > 1.0 else v


# ------------------------------------------------------------------ patterns
# Each returns (height, mask): both size x size lists in [0,1]; all wrap at the edges.
# mask = how much of the "secondary" colour to use (mortar, grout, seams ...).

def _grid(size: int, fill: float = 0.0) -> list[list[float]]:
    return [[fill] * size for _ in range(size)]


def _flat(size, args, rng):
    return _grid(size, 0.5), _grid(size, 0.0)


def _noise(size, args, rng):
    n1 = value_noise(size, 8, rng)
    n2 = value_noise(size, 32, rng)
    h = [[_clamp01(0.65 * n1[y][x] + 0.35 * n2[y][x]) for x in range(size)] for y in range(size)]
    mask = _grid(size, 0.0)
    crack = args.get("cracks", 0)
    for _ in range(int(crack)):  # thin wrapped dark lines
        x, y = rng.randrange(size), rng.randrange(size)
        dx, dy = rng.choice((-1, 0, 1)), rng.choice((-1, 1))
        for _i in range(rng.randrange(size // 8, size // 2)):
            h[y % size][x % size] *= 0.4
            mask[y % size][x % size] = 0.6
            x += dx if rng.random() < 0.7 else rng.choice((-1, 0, 1))
            y += dy
    return h, mask


def _bricks(size, args, rng):
    rows = int(args.get("rows", 8))
    cols = int(args.get("cols", 4))
    mortar = int(args.get("mortar", 6))
    bh = size / rows
    bw = size / cols
    h = _grid(size)
    mask = _grid(size)
    tone = {}
    n = value_noise(size, 16, rng)
    for y in range(size):
        r = int(y / bh)
        yin = y - r * bh
        shift = (bw / 2.0) if r % 2 else 0.0
        for x in range(size):
            xs = (x + shift) % size
            c = int(xs / bw)
            xin = xs - c * bw
            d = min(xin, bw - xin, yin, bh - yin)
            if (r, c) not in tone:
                tone[(r, c)] = rng.random()
            if d < mortar / 2.0:
                h[y][x] = 0.08
                mask[y][x] = 1.0
            else:
                edge = _clamp01((d - mortar / 2.0) / 4.0)
                h[y][x] = _clamp01(0.55 + 0.25 * edge + 0.15 * tone[(r, c)] + 0.1 * (n[y][x] - 0.5))
    return h, mask


def _tiles(size, args, rng):
    cols = int(args.get("cols", 4))
    rows = int(args.get("rows", cols))
    grout = int(args.get("grout", 4))
    tw = size / cols
    th = size / rows
    h = _grid(size)
    mask = _grid(size)
    tone = {}
    n = value_noise(size, 16, rng)
    for y in range(size):
        r = int(y / th)
        yin = y - r * th
        for x in range(size):
            c = int(x / tw)
            xin = x - c * tw
            d = min(xin, tw - xin, yin, th - yin)
            if (r, c) not in tone:
                tone[(r, c)] = rng.random()
            if d < grout / 2.0:
                h[y][x] = 0.15
                mask[y][x] = 1.0
            else:
                h[y][x] = _clamp01(0.7 + 0.06 * tone[(r, c)] + 0.04 * (n[y][x] - 0.5))
    return h, mask


def _plates(size, args, rng):
    cols = int(args.get("cols", 2))
    rows = int(args.get("rows", 2))
    seam = int(args.get("seam", 6))
    rivet = int(args.get("rivet", 7))
    pw = size / cols
    ph = size / rows
    h = _grid(size)
    mask = _grid(size)
    n = value_noise(size, 16, rng)
    for y in range(size):
        yin = y % ph
        for x in range(size):
            xin = x % pw
            d = min(xin, pw - xin, yin, ph - yin)
            base = 0.62 + 0.06 * (n[y][x] - 0.5)
            if d < seam / 2.0:
                base = 0.18
                mask[y][x] = 0.8
            h[y][x] = base
    margin = 22.0
    for r in range(rows):
        for c in range(cols):
            for fx, fy in ((margin, margin), (pw - margin, margin), (margin, ph - margin),
                           (pw - margin, ph - margin)):
                cx, cy = c * pw + fx, r * ph + fy
                for yy in range(int(cy - rivet - 1), int(cy + rivet + 2)):
                    for xx in range(int(cx - rivet - 1), int(cx + rivet + 2)):
                        dist = math.hypot(xx - cx, yy - cy)
                        if dist <= rivet:
                            bump = math.sqrt(max(0.0, 1.0 - (dist / rivet) ** 2))
                            px, py = xx % size, yy % size
                            h[py][px] = max(h[py][px], 0.62 + 0.38 * bump)
    return h, mask


def _planks(size, args, rng):
    planks = int(args.get("planks", 4))
    gap = int(args.get("gap", 6))
    pw = size / planks
    h = _grid(size)
    mask = _grid(size)
    grain = value_noise(size, 4, rng)
    fine = [[rng.random() for _ in range(size // 4)] for _ in range(planks)]
    for x in range(size):
        p = int(x / pw)
        xin = x - p * pw
        d = min(xin, pw - xin)
        for y in range(size):
            g = fine[p][(x // 4) % len(fine[p])]
            wood = 0.55 + 0.2 * math.sin((x * 0.35) + 6.0 * grain[y][x] + g * 6.0) * 0.5
            if d < gap / 2.0:
                h[y][x] = 0.1
                mask[y][x] = 1.0
            else:
                h[y][x] = _clamp01(wood)
    # frame (wrapped border) makes it read as a crate side
    frame = int(args.get("frame", 0))
    if frame:
        for y in range(size):
            for x in range(size):
                if min(x, size - 1 - x, y, size - 1 - y) < frame:
                    h[y][x] = _clamp01(h[y][x] * 0.8 + 0.1)
    return h, mask


_PATTERN_FUNCS = {
    "flat": _flat, "noise": _noise, "bricks": _bricks, "tiles": _tiles, "plates": _plates, "planks": _planks,
}


def height_field(pattern: str, size: int, args: dict, rng: random.Random):
    if pattern not in _PATTERN_FUNCS:
        raise RecipeError("unknown pattern %r" % pattern)
    return _PATTERN_FUNCS[pattern](size, args, rng)


# ------------------------------------------------------------------ maps

def normal_rows(h: list[list[float]], strength: float, green_up: bool) -> list[bytes]:
    size = len(h)
    rows = []
    for y in range(size):
        ym, yp = h[(y - 1) % size], h[(y + 1) % size]
        row = bytearray()
        for x in range(size):
            dx = (h[y][(x + 1) % size] - h[y][(x - 1) % size]) * 0.5
            dy = (yp[x] - ym[x]) * 0.5
            nx, ny, nz = -dx * strength, -dy * strength, 1.0
            if green_up:
                ny = -ny
            inv = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz)
            row += bytes((int(round((nx * inv + 1.0) * 127.5)), int(round((ny * inv + 1.0) * 127.5)),
                          int(round((nz * inv + 1.0) * 127.5))))
        rows.append(bytes(row))
    return rows


def _lerp(a, b, t):
    return a + (b - a) * t


def generate_texture(spec: dict, size: int, green_up: bool = False) -> dict[str, tuple[int, list[bytes]]]:
    """Returns {suffix: (channels, rows)} for the maps requested in spec['maps']."""
    validate_spec(spec, size)
    name = spec["name"]
    rng = random.Random(zlib.crc32(name.encode()))
    h, mask = height_field(spec["pattern"], size, spec.get("pattern_args", {}), rng)
    maps = spec.get("maps", ["diffuse", "norm", "gloss", "hmap"])
    base = spec.get("base", [128, 128, 128])
    second = spec.get("secondary", [64, 64, 64])
    variation = float(spec.get("variation", 0.1))
    noise = value_noise(size, 32, rng)
    out: dict[str, tuple[int, list[bytes]]] = {}
    if "diffuse" in maps:
        rows = []
        for y in range(size):
            row = bytearray()
            for x in range(size):
                m = mask[y][x]
                shade = 0.8 + 0.4 * h[y][x]
                v = 1.0 + variation * (noise[y][x] - 0.5) * 2.0
                for ch in range(3):
                    c = _lerp(base[ch] * v, second[ch], m) * shade
                    row.append(0 if c < 0 else 255 if c > 255 else int(c))
            rows.append(bytes(row))
        out[""] = (3, rows)
    if "norm" in maps:
        out["_norm"] = (3, normal_rows(h, float(spec.get("height_strength", 2.0)), green_up))
    if "gloss" in maps:
        g = spec.get("gloss", {})
        smooth = float(g.get("smoothness", 0.3))
        metal = float(g.get("metalness", 0.0))
        spec_i = float(g.get("specular", 0.5))
        ao_h = bool(g.get("ao_from_height", False))
        rows = []
        for y in range(size):
            row = bytearray()
            for x in range(size):
                ao = _lerp(1.0, h[y][x], 0.5) if ao_h else 1.0
                row += bytes((int(round(smooth * 255)), int(round(metal * 255)),
                              int(round(ao * 255)), int(round(spec_i * 255))))
            rows.append(bytes(row))
        out["_gloss"] = (4, rows)
    if "hmap" in maps:
        out["_hmap"] = (3, [bytes(v for px in row for v in (int(px * 255),) * 3) for row in h])
    return out


def validate_spec(spec: dict, size: int) -> None:
    name = spec.get("name")
    if not name:
        raise RecipeError("texture without a name")
    if len(name) > MAX_NAME or not NAME_RE.match(name):
        raise RecipeError("bad texture name %r" % name)
    if spec.get("pattern") not in PATTERNS:
        raise RecipeError("unknown pattern %r for %s" % (spec.get("pattern"), name))
    if size < 4 or size & (size - 1):
        raise RecipeError("size %r is not a power of two" % size)


def sky_faces(spec: dict) -> dict[str, tuple[int, list[bytes]]]:
    size = int(spec.get("size", 256))
    if size < 4 or size & (size - 1):
        raise RecipeError("sky size %r is not a power of two" % size)
    rng = random.Random(zlib.crc32(spec["name"].encode()))
    zen, hor, gnd = spec["zenith"], spec["horizon"], spec["ground"]
    clouds = value_noise(size, 8, rng)
    faces = {}
    for suffix in SKY_SUFFIXES:
        rows = []
        for y in range(size):
            row = bytearray()
            t = y / (size - 1)
            for x in range(size):
                if suffix == "up":
                    col = [_lerp(zen[c], hor[c], 0.35) for c in range(3)]
                    k = max(0.0, clouds[y][x] - 0.55) * 2.2
                    col = [_lerp(col[c], 255, k) for c in range(3)]
                elif suffix == "dn":
                    col = list(gnd)
                else:
                    if t < 0.5:
                        col = [_lerp(zen[c], hor[c], t * 2.0) for c in range(3)]
                        k = max(0.0, clouds[y][x] - 0.6) * 1.5 * (1.0 - t * 2.0)
                        col = [_lerp(col[c], 255, k) for c in range(3)]
                    else:
                        col = [_lerp(hor[c], gnd[c], (t - 0.5) * 2.0) for c in range(3)]
                row += bytes(int(max(0, min(255, c))) for c in col)
            rows.append(bytes(row))
        faces[suffix] = (3, rows)
    return faces


SPECIAL_COLOURS = {"sky": (90, 140, 220), "origin": (255, 160, 0), "null": (60, 60, 60), "clip": (200, 0, 200)}


def special_texture(name: str, size: int = 16) -> tuple[int, list[bytes]]:
    if name not in SPECIAL_COLOURS:
        raise RecipeError("unknown special texture %r" % name)
    return 3, [bytes(SPECIAL_COLOURS[name] * size) for _ in range(size)]


# ------------------------------------------------------------------ driver

def _write(path: str, channels: int, rows: list[bytes]) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as fp:
        fp.write(tga_bytes(len(rows[0]) // channels, len(rows), channels, rows))


def _up_to_date(outputs: list[str], inputs: list[str]) -> bool:
    if not all(os.path.exists(p) for p in outputs):
        return False
    newest_in = max(os.path.getmtime(p) for p in inputs)
    return min(os.path.getmtime(p) for p in outputs) >= newest_in


def run(recipe_dir: str, out_dir: str, green_up: bool = False, force: bool = False,
        script_path: str | None = None) -> tuple[int, int]:
    """Returns (generated, skipped) texture counts."""
    script_path = script_path or os.path.abspath(__file__)
    generated = skipped = 0
    recipes = sorted(f for f in os.listdir(recipe_dir) if f.endswith(".json"))
    if not recipes:
        raise RecipeError("no recipe files in %s" % recipe_dir)
    for fname in recipes:
        rpath = os.path.join(recipe_dir, fname)
        with open(rpath, "r", encoding="utf-8") as fp:
            data = json.load(fp)
        size = int(data.get("size", 512))
        tex_dir = os.path.join(out_dir, "textures")
        for spec in data.get("textures", []):
            validate_spec(spec, size)
            maps = spec.get("maps", ["diffuse", "norm", "gloss", "hmap"])
            suffixes = {"diffuse": "", "norm": "_norm", "gloss": "_gloss", "hmap": "_hmap"}
            outs = [os.path.join(tex_dir, spec["name"] + suffixes[m] + ".tga") for m in maps]
            marker_inputs = [rpath, script_path]
            if not force and _up_to_date(outs, marker_inputs):
                skipped += 1
                continue
            for suffix, (ch, rows) in generate_texture(spec, size, green_up).items():
                _write(os.path.join(tex_dir, spec["name"] + suffix + ".tga"), ch, rows)
            generated += 1
        for special in data.get("specials", []):
            path = os.path.join(tex_dir, special + ".tga")
            if force or not _up_to_date([path], [rpath, script_path]):
                ch, rows = special_texture(special)
                _write(path, ch, rows)
        for sky in data.get("skies", []):
            outs = [os.path.join(out_dir, "gfx", "env", sky["name"] + s + ".tga") for s in SKY_SUFFIXES]
            if not force and _up_to_date(outs, [rpath, script_path]):
                continue
            for suffix, (ch, rows) in sky_faces(sky).items():
                _write(os.path.join(out_dir, "gfx", "env", sky["name"] + suffix + ".tga"), ch, rows)
    return generated, skipped


def main(argv: list[str]) -> int:
    if sys.version_info < (3, 10):
        print("Python 3.10+ required", file=sys.stderr)
        return 2
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--recipes", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--green-up", action="store_true")
    ap.add_argument("--force", action="store_true")
    args = ap.parse_args(argv)
    try:
        generated, skipped = run(args.recipes, args.out, args.green_up, args.force)
    except (RecipeError, OSError, json.JSONDecodeError) as exc:
        print("texture generation failed: %s" % exc, file=sys.stderr)
        return 2
    print("textures: %d generated, %d up to date" % (generated, skipped))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
