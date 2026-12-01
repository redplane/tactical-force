"""SyPB waypoint file (.pwf, "PODWAY!" version 7) writer for the Tactical Force map pipeline (stdlib only, P14g).

The layout is the one game_shared/nav/tf_nav_pwf.cpp reads: an 80 byte header (magic "PODWAY!" + NUL, int32 version, int32 count,
map name 32 bytes, author 32 bytes) followed by `count` records of 204 bytes (int32 index, uint32 flags, float origin xyz, float radius,
16 reserved bytes, int16 link targets [8] (-1 = none), uint16 link flags [8], float jump velocity xyz [8], int32 link distances [8], 4 reserved bytes).
"""
from __future__ import annotations

import struct
from dataclasses import dataclass, field
from typing import BinaryIO, Sequence

MAGIC = b"PODWAY!\x00"
VERSION = 7
HEADER_SIZE = 80
RECORD_SIZE = 204
MAX_LINKS = 8
MAX_NODES = 1024
NAME_SIZE = 32


class PwfError(Exception):
    """Invalid waypoint description."""


@dataclass
class Link:
    to: int
    flags: int = 0
    distance: int = 0
    velocity: tuple[float, float, float] = (0.0, 0.0, 0.0)


@dataclass
class Node:
    origin: tuple[float, float, float]
    flags: int = 0
    radius: float = 0.0
    links: list[Link] = field(default_factory=list)


def _name(text: str, what: str) -> bytes:
    raw = text.encode("ascii")
    if len(raw) > NAME_SIZE - 1:
        raise PwfError("%s %r is longer than %d characters" % (what, text, NAME_SIZE - 1))
    return raw.ljust(NAME_SIZE, b"\x00")


def pack(map_name: str, author: str, nodes: Sequence[Node]) -> bytes:
    count = len(nodes)
    if count < 1 or count > MAX_NODES:
        raise PwfError("node count %d is outside 1..%d" % (count, MAX_NODES))
    out = bytearray()
    out += MAGIC
    out += struct.pack("<ii", VERSION, count)
    out += _name(map_name, "map name")
    out += _name(author, "author")
    assert len(out) == HEADER_SIZE
    for index, node in enumerate(nodes):
        if len(node.links) > MAX_LINKS:
            raise PwfError("node %d has %d links (max %d)" % (index, len(node.links), MAX_LINKS))
        rec = bytearray()
        rec += struct.pack("<iI", index, node.flags)
        rec += struct.pack("<4f", node.origin[0], node.origin[1], node.origin[2], node.radius)
        rec += b"\x00" * 16
        targets = [-1] * MAX_LINKS
        flags = [0] * MAX_LINKS
        vel = [(0.0, 0.0, 0.0)] * MAX_LINKS
        dist = [0] * MAX_LINKS
        for slot, link in enumerate(node.links):
            if link.to < 0 or link.to >= count or link.to == index:
                raise PwfError("node %d links to %d (valid 0..%d, not itself)" % (index, link.to, count - 1))
            targets[slot] = link.to
            flags[slot] = link.flags
            vel[slot] = link.velocity
            dist[slot] = link.distance
        rec += struct.pack("<8h", *targets)
        rec += struct.pack("<8H", *flags)
        for v in vel:
            rec += struct.pack("<3f", *v)
        rec += struct.pack("<8i", *dist)
        rec += b"\x00" * 4
        assert len(rec) == RECORD_SIZE
        out += rec
    return bytes(out)


def write_pwf(fp: BinaryIO, map_name: str, author: str, nodes: Sequence[Node]) -> None:
    fp.write(pack(map_name, author, nodes))
