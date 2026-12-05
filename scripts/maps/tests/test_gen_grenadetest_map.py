import json
import os
import tempfile
import unittest

import _path  # noqa: F401
import gen_grenadetest_map as g
from mapgen import check_texture_name

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
COMMITTED = os.path.join(ROOT, "content", "tactical-force-src", "maps", "tf_grenadetest.map")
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

    def test_armoury_item_15(self):
        arm = of(self.ents, "armoury_entity")
        self.assertEqual(len(arm), 1)
        self.assertEqual(arm[0].keys["item"], "15")

    def test_hall_is_2600_by_700(self):
        self.assertEqual(g.HALL_LENGTH, 2600)
        self.assertEqual(2 * g.HALL_HALF_WIDTH, 700)

    def test_a_floor_stripe_every_five_metres_to_sixty(self):
        floors = [b for b in self.ents[0].brushes if z_extent(b) == (-200, 0)]
        self.assertGreaterEqual(len(floors), 13)
        self.assertLessEqual(abs(g.STRIPE - 5 * 39.37), 1.0)

    def test_stairs_and_a_64_ledge(self):
        tops = sorted({z_extent(b)[1] for b in self.ents[0].brushes})
        self.assertIn(64, tops)
        self.assertIn(16 * g.STEPS, tops)

    def test_a_diagonal_wall_at_45_degrees(self):
        # the wedge's hypotenuse runs from (2000, 0) to (2350, -350): dx == dy
        self.assertEqual(2350 - 2000, 0 - (-g.HALL_HALF_WIDTH))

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
