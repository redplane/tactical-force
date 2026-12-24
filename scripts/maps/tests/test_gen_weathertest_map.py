import json
import os
import unittest

import _path  # noqa: F401
import gen_weathertest_map as g

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
COMMITTED = os.path.join(ROOT, "content", "tactical-force-src", "maps", "tf_weather.map")
RECIPE = os.path.join(ROOT, "content", "tactical-force-src", "texgen", "tf_dev.json")


def of(ents, cls):
    return [e for e in ents if e.classname == cls]


def brush_bounds(brush):
    xs, ys, zs = [], [], []
    for f in brush:
        for p in (f.p0, f.p1, f.p2):
            xs.append(p[0]); ys.append(p[1]); zs.append(p[2])
    return (min(xs), min(ys), min(zs)), (max(xs), max(ys), max(zs))


class MapContentTests(unittest.TestCase):
    def setUp(self):
        self.ents = g.generate()

    def test_spawns_in_each_part_and_a_start(self):
        self.assertEqual(len(of(self.ents, "info_player_start")), 1)
        pts = [tuple(float(v) for v in e.keys["origin"].split()) for e in of(self.ents, "info_player_deathmatch")]
        self.assertGreaterEqual(len(pts), 3)
        self.assertTrue(any(0 < x < 1024 and 0 < y < 1024 for x, y, _ in pts), "a courtyard spawn")
        self.assertTrue(any(-640 < x < -32 and 0 < y < 512 for x, y, _ in pts), "a room spawn")
        self.assertTrue(any(384 < x < 640 and -640 < y < 0 for x, y, _ in pts), "a tunnel spawn")

    def test_sky_only_in_the_ceiling(self):
        # one sky brush, above the top of the interior, covering the whole shell
        ceilings = [b for b in self.ents[0].brushes if any(f.texture == "sky" for f in b)]
        self.assertEqual(len(ceilings), 1)
        lo, hi = brush_bounds(ceilings[0])
        self.assertEqual(lo[2], g.TOP)

    def test_every_grid_coordinate_is_a_multiple_of_16(self):
        for b in self.ents[0].brushes:
            lo, hi = brush_bounds(b)
            for v in lo + hi:
                self.assertEqual(v % 16, 0)

    def test_the_window_is_open(self):
        # no brush fills the window opening (x -32..0, y 192..320, z 64..160)
        for b in self.ents[0].brushes:
            lo, hi = brush_bounds(b)
            if hi[0] <= -32 or lo[0] >= 0:
                continue
            overlap = (lo[1] < 320 and hi[1] > 192) and (lo[2] < 160 and hi[2] > 64)
            self.assertFalse(overlap, (lo, hi))

    def test_textures_are_known(self):
        with open(RECIPE, encoding="utf-8") as fp:
            data = json.load(fp)
        known = {t["name"] for t in data["textures"]} | set(data["specials"])
        used = {f.texture for e in self.ents for b in e.brushes for f in b}
        self.assertTrue(used <= known, used - known)

    def test_no_wad_key(self):
        self.assertNotIn("wad", self.ents[0].keys)

    def test_render_is_deterministic(self):
        self.assertEqual(g.render(), g.render())


class CommittedTests(unittest.TestCase):
    def test_committed_map_is_up_to_date(self):
        if not os.path.exists(COMMITTED):
            self.skipTest("map not generated yet")
        self.assertEqual(g.main(["--out", COMMITTED, "--check"]), 0)


if __name__ == "__main__":
    unittest.main()
