"""Offline BSP check for Tactical Force maps (P5 design section 6.3). Standard library only.

CLI: bspcheck.py <bsp> [--require-deluxe] [--min-cubemaps N] [--require-worldlights] [--expect-entity CLASS=N ...]
Exit: 0 pass, 9 check failed, 2 unreadable or malformed BSP.
"""
from __future__ import annotations

import argparse
import struct
import sys
from dataclasses import dataclass

HEADER_LUMPS = 15
EXTRA_LUMPS = 12
LUMP_ENTITIES = 0
LUMP_TEXTURES = 2
LUMP_LIGHTING = 8
XLUMP_LIGHTVECS = 0
XLUMP_CUBEMAPS = 2
XLUMP_WORLDLIGHTS = 5
CUBEMAP_SIZE = 8
WORLDLIGHT_SIZE = 60          # sizeof(dworldlight_t) with natural alignment (common/bspfile.h)
IDEXTRAHEADER = 0x48534158    # 'XASH'
HLBSP_VERSION = 30


class BspFormatError(Exception):
    """Bad magic, truncated lump or a lump size that is not a multiple of the record size."""


@dataclass(frozen=True)
class BspInfo:
    version: int
    extra_version: "int | None"
    light_bytes: int
    deluxe_bytes: int
    num_cubemaps: int
    num_worldlights: int
    textures: list
    entities: list


def _lump(data: bytes, ofs: int, length: int, what: str) -> bytes:
    if ofs < 0 or length < 0 or ofs + length > len(data):
        raise BspFormatError("lump %s is outside the file (ofs=%d len=%d size=%d)" % (what, ofs, length, len(data)))
    return data[ofs:ofs + length]


def parse_entities(blob: bytes) -> list:
    text = blob.decode("latin-1").rstrip("\0")
    ents, cur = [], None
    for raw in text.splitlines():
        line = raw.strip()
        if line == "{":
            cur = {}
        elif line == "}":
            if cur is not None:
                ents.append(cur)
            cur = None
        elif cur is not None and line.startswith('"'):
            parts = line.split('"')
            if len(parts) >= 4:
                cur[parts[1]] = parts[3]
    return ents


def read_bsp(path: str) -> BspInfo:
    try:
        with open(path, "rb") as fp:
            data = fp.read()
    except OSError as exc:
        raise BspFormatError("cannot read %s: %s" % (path, exc)) from exc
    base = 4 + HEADER_LUMPS * 8
    if len(data) < base:
        raise BspFormatError("file is smaller than the BSP header")
    version = struct.unpack_from("<i", data, 0)[0]
    lumps = [struct.unpack_from("<ii", data, 4 + i * 8) for i in range(HEADER_LUMPS)]
    extra_version = None
    xl: list = []
    if len(data) >= base + 8 + EXTRA_LUMPS * 8:
        ident, ever = struct.unpack_from("<ii", data, base)
        if ident == IDEXTRAHEADER:
            extra_version = ever
            xl = [struct.unpack_from("<ii", data, base + 8 + i * 8) for i in range(EXTRA_LUMPS)]
    light = _lump(data, *lumps[LUMP_LIGHTING], "LIGHTING")
    tex = _lump(data, *lumps[LUMP_TEXTURES], "TEXTURES")
    ents = parse_entities(_lump(data, *lumps[LUMP_ENTITIES], "ENTITIES"))
    textures: list = []
    if len(tex) >= 4:
        count = struct.unpack_from("<i", tex, 0)[0]
        if count < 0 or 4 + 4 * count > len(tex):
            raise BspFormatError("bad texture directory")
        for i in range(count):
            off = struct.unpack_from("<i", tex, 4 + 4 * i)[0]
            if off < 0:
                continue
            if off + 16 > len(tex):
                raise BspFormatError("texture %d header outside lump" % i)
            textures.append(tex[off:off + 16].split(b"\0")[0].decode("latin-1"))
    deluxe = cubes = lights = 0
    if extra_version is not None:
        deluxe = len(_lump(data, *xl[XLUMP_LIGHTVECS], "LIGHTVECS"))
        cube_len = len(_lump(data, *xl[XLUMP_CUBEMAPS], "CUBEMAPS"))
        if cube_len % CUBEMAP_SIZE:
            raise BspFormatError("cubemap lump size %d is not a multiple of %d" % (cube_len, CUBEMAP_SIZE))
        cubes = cube_len // CUBEMAP_SIZE
        wl_len = len(_lump(data, *xl[XLUMP_WORLDLIGHTS], "WORLDLIGHTS"))
        if wl_len % WORLDLIGHT_SIZE:
            raise BspFormatError("worldlight lump size %d is not a multiple of %d" % (wl_len, WORLDLIGHT_SIZE))
        lights = wl_len // WORLDLIGHT_SIZE
    return BspInfo(version, extra_version, len(light), deluxe, cubes, lights, textures, ents)


def check(info: BspInfo, *, require_deluxe: bool = False, min_cubemaps: int = 0,
          require_worldlights: bool = False, expect_entities: "dict | None" = None) -> list:
    problems = []
    if info.version != HLBSP_VERSION:
        problems.append("BSP version is %d, expected %d" % (info.version, HLBSP_VERSION))
    if require_deluxe:
        if info.extra_version != 4:
            problems.append("no XASH extra header version 4 (extra_version=%s)" % info.extra_version)
        elif info.deluxe_bytes <= 0:
            problems.append("no deluxemap data (LUMP_LIGHTVECS is empty)")
        elif info.deluxe_bytes != info.light_bytes:
            problems.append("deluxemap size %d differs from lightmap size %d" % (info.deluxe_bytes, info.light_bytes))
    if info.num_cubemaps < min_cubemaps:
        problems.append("%d cubemaps, need at least %d" % (info.num_cubemaps, min_cubemaps))
    if require_worldlights and info.num_worldlights <= 0:
        problems.append("no world lights (LUMP_WORLDLIGHTS is empty)")
    for classname, want in (expect_entities or {}).items():
        have = sum(1 for e in info.entities if e.get("classname") == classname)
        if have != want:
            problems.append("entity %s: found %d, expected %d" % (classname, have, want))
    return problems


def summary(path: str, info: BspInfo) -> str:
    return "%s: v%d extra%s light=%dB deluxe=%dB cubemaps=%d worldlights=%d textures=%d" % (
        path, info.version, info.extra_version if info.extra_version is not None else "-",
        info.light_bytes, info.deluxe_bytes, info.num_cubemaps, info.num_worldlights, len(info.textures))


def main(argv: list) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("bsp")
    ap.add_argument("--require-deluxe", action="store_true")
    ap.add_argument("--min-cubemaps", type=int, default=0)
    ap.add_argument("--require-worldlights", action="store_true")
    ap.add_argument("--expect-entity", action="append", default=[], metavar="CLASS=N")
    args = ap.parse_args(argv)
    expect = {}
    for item in args.expect_entity:
        name, _, count = item.partition("=")
        expect[name] = int(count)
    try:
        info = read_bsp(args.bsp)
    except BspFormatError as exc:
        print("bspcheck: %s" % exc, file=sys.stderr)
        return 2
    print(summary(args.bsp, info))
    problems = check(info, require_deluxe=args.require_deluxe, min_cubemaps=args.min_cubemaps,
                     require_worldlights=args.require_worldlights, expect_entities=expect)
    for p in problems:
        print("bspcheck: FAIL: %s" % p, file=sys.stderr)
    return 9 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
