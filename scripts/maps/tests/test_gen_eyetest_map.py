import json
import os
import tempfile
import unittest

import _path  # noqa: F401
import gen_eyetest_map as g
from mapgen import check_texture_name

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
COMMITTED = os.path.join(ROOT, "content", "tactical-force-src", "maps", "tf_eyetest.map")
RECIPE = os.path.join(ROOT, "content", "tactical-force-src", "texgen", "tf_dev.json")


def of(ents, cls):
    return [e for e in ents if e.classname == cls]


def z_extent(brush):
    zs = [p[2] for f in brush for p in (f.p0, f.p1, f.p2)]
    return min(zs), max(zs)


class MapContentTests(unittest.TestCase):
    def setUp(self):
        self.ents = g.generate()

    def test_spawns(self):
        self.assertGreaterEqual(len(of(self.ents, "info_player_start")), 1)
        self.assertGreaterEqual(len(of(self.ents, "info_player_deathmatch")), 4)

    def test_has_cubemaps_for_the_bsp_check(self):
        self.assertGreaterEqual(len(of(self.ents, "env_cubemap")), 1)

    def test_one_water_with_skin_minus_3(self):
        water = of(self.ents, "func_water")
        self.assertEqual(len(water), 1)
        self.assertEqual(water[0].keys["skin"], "-3")
        self.assertEqual(water[0].keys["rendermode"], "2")

    def test_deep_end_is_at_least_128_deep(self):
        depths = [-z_extent(b)[0] for b in of(self.ents, "func_water")[0].brushes]
        self.assertGreaterEqual(max(depths), 128)
        self.assertTrue(any(0 < d < 64 for d in depths), depths)  # a shallow end for wading

    def test_one_ladder_to_a_128_ledge(self):
        ladders = of(self.ents, "func_ladder")
        self.assertEqual(len(ladders), 1)
        self.assertEqual(z_extent(ladders[0].brushes[0])[1], 128)

    def test_vent_is_36_high(self):
        self.assertEqual(g.VENT_HEIGHT, 36)
        world = self.ents[0].brushes
        self.assertTrue(any(z_extent(b)[0] == g.VENT_HEIGHT for b in world))

    def test_no_wad_key(self):
        self.assertNotIn("wad", self.ents[0].keys)

    def test_texture_names_are_valid_and_known(self):
        with open(RECIPE, encoding="utf-8") as fp:
            data = json.load(fp)
        known = {t["name"] for t in data["textures"]} | set(data["specials"])
        used = {f.texture for e in self.ents for b in e.brushes for f in b}
        for name in used:
            check_texture_name(name)
        self.assertTrue(used <= known, used - known)


class CheckModeTests(unittest.TestCase):
    def test_committed_file_is_current(self):
        self.assertEqual(g.main(["--check", "--out", COMMITTED]), 0)

    def test_modified_copy_differs(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "m.map")
            with open(COMMITTED, "r", newline="") as src, open(path, "w", newline="") as dst:
                dst.write(src.read() + "// edit\n")
            self.assertEqual(g.main(["--check", "--out", path]), 1)

    def test_missing_file_differs(self):
        with tempfile.TemporaryDirectory() as tmp:
            self.assertEqual(g.main(["--check", "--out", os.path.join(tmp, "nope.map")]), 1)

    def test_write_then_check(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "sub", "m.map")
            self.assertEqual(g.main(["--out", path]), 0)
            self.assertEqual(g.main(["--check", "--out", path]), 0)


if __name__ == "__main__":
    unittest.main()
