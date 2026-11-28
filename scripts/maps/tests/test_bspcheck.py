import os
import struct
import tempfile
import unittest

import _path  # noqa: F401
import bspcheck as bc


def build_bsp(version=30, extra=True, light=64, deluxe=64, cubes=3, worldlights=3, cube_bytes=None,
              textures=("tf_a", "tf_b"), entities=None, truncate=0):
    ents = entities or '{\n"classname" "worldspawn"\n}\n{\n"classname" "func_physbox"\n}\n'
    ent_blob = ents.encode("latin-1") + b"\0"
    tex = struct.pack("<i", len(textures))
    offs = []
    body = b""
    base = 4 + 4 * len(textures)
    for name in textures:
        offs.append(base + len(body))
        body += name.encode().ljust(16, b"\0") + b"\0" * 24
    tex_blob = tex + b"".join(struct.pack("<i", o) for o in offs) + body
    light_blob = b"\1" * light
    xl = [b""] * bc.EXTRA_LUMPS
    xl[bc.XLUMP_LIGHTVECS] = b"\2" * deluxe
    xl[bc.XLUMP_CUBEMAPS] = b"\3" * (cube_bytes if cube_bytes is not None else cubes * bc.CUBEMAP_SIZE)
    xl[bc.XLUMP_WORLDLIGHTS] = b"\4" * (worldlights * bc.WORLDLIGHT_SIZE)
    lumps = [b""] * bc.HEADER_LUMPS
    lumps[bc.LUMP_ENTITIES] = ent_blob
    lumps[bc.LUMP_TEXTURES] = tex_blob
    lumps[bc.LUMP_LIGHTING] = light_blob
    header_size = 4 + bc.HEADER_LUMPS * 8 + (8 + bc.EXTRA_LUMPS * 8 if extra else 0)
    pos = header_size
    header = struct.pack("<i", version)
    data = b""
    for blob in lumps:
        header += struct.pack("<ii", pos + len(data), len(blob))
        data += blob
    extra_hdr = b""
    if extra:
        extra_hdr = struct.pack("<ii", bc.IDEXTRAHEADER, 4)
        for blob in xl:
            extra_hdr += struct.pack("<ii", pos + len(data), len(blob))
            data += blob
    out = header + extra_hdr + data
    return out[:len(out) - truncate] if truncate else out


class BspTestCase(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)

    def write(self, data, name="m.bsp"):
        path = os.path.join(self.tmp.name, name)
        with open(path, "wb") as fp:
            fp.write(data)
        return path


class ReadTests(BspTestCase):
    def test_full_map(self):
        info = bc.read_bsp(self.write(build_bsp()))
        self.assertEqual((info.version, info.extra_version), (30, 4))
        self.assertEqual((info.light_bytes, info.deluxe_bytes), (64, 64))
        self.assertEqual((info.num_cubemaps, info.num_worldlights), (3, 3))
        self.assertEqual(info.textures, ["tf_a", "tf_b"])
        self.assertEqual([e["classname"] for e in info.entities], ["worldspawn", "func_physbox"])

    def test_no_extra_header(self):
        info = bc.read_bsp(self.write(build_bsp(extra=False)))
        self.assertIsNone(info.extra_version)
        self.assertEqual((info.deluxe_bytes, info.num_cubemaps), (0, 0))

    def test_bad_cubemap_size(self):
        with self.assertRaises(bc.BspFormatError):
            bc.read_bsp(self.write(build_bsp(cube_bytes=20)))

    def test_truncated_and_tiny_and_missing(self):
        with self.assertRaises(bc.BspFormatError):
            bc.read_bsp(self.write(build_bsp(truncate=10)))
        with self.assertRaises(bc.BspFormatError):
            bc.read_bsp(self.write(b"abc"))
        with self.assertRaises(bc.BspFormatError):
            bc.read_bsp(os.path.join(self.tmp.name, "missing.bsp"))

    def test_bad_worldlight_size(self):
        data = bytearray(build_bsp())
        # corrupt the worldlight lump length (extra lump 5)
        pos = 4 + bc.HEADER_LUMPS * 8 + 8 + bc.XLUMP_WORLDLIGHTS * 8 + 4
        struct.pack_into("<i", data, pos, 61)
        with self.assertRaises(bc.BspFormatError):
            bc.read_bsp(self.write(bytes(data)))


class CheckTests(unittest.TestCase):
    def info(self, **kw):
        base = dict(version=30, extra_version=4, light_bytes=64, deluxe_bytes=64, num_cubemaps=3,
                    num_worldlights=3, textures=[], entities=[{"classname": "func_physbox"}])
        base.update(kw)
        return bc.BspInfo(**base)

    def test_pass(self):
        self.assertEqual(bc.check(self.info(), require_deluxe=True, min_cubemaps=3, require_worldlights=True,
                                  expect_entities={"func_physbox": 1}), [])

    def test_deluxe_failures(self):
        self.assertTrue(bc.check(self.info(extra_version=None), require_deluxe=True))
        self.assertTrue(bc.check(self.info(deluxe_bytes=0), require_deluxe=True))
        self.assertTrue(bc.check(self.info(deluxe_bytes=32), require_deluxe=True))
        self.assertEqual(bc.check(self.info(deluxe_bytes=0), require_deluxe=False), [])

    def test_other_failures(self):
        self.assertTrue(bc.check(self.info(version=29)))
        self.assertTrue(bc.check(self.info(num_cubemaps=0), min_cubemaps=1))
        self.assertTrue(bc.check(self.info(num_worldlights=0), require_worldlights=True))
        self.assertTrue(bc.check(self.info(), expect_entities={"func_physbox": 2}))


class MainTests(BspTestCase):
    def test_exit_codes(self):
        good = self.write(build_bsp())
        self.assertEqual(bc.main([good, "--require-deluxe", "--min-cubemaps", "3", "--require-worldlights",
                                  "--expect-entity", "func_physbox=1"]), 0)
        no_deluxe = self.write(build_bsp(extra=False), "n.bsp")
        self.assertEqual(bc.main([no_deluxe, "--require-deluxe"]), 9)
        self.assertEqual(bc.main([os.path.join(self.tmp.name, "missing.bsp")]), 2)


if __name__ == "__main__":
    unittest.main()
