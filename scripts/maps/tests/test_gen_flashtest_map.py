import json
import os
import tempfile
import unittest

import _path  # noqa: F401
import gen_flashtest_map as g

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
COMMITTED = os.path.join(ROOT, "content", "tactical-force-src", "maps", "tf_flashtest.map")
RECIPE = os.path.join(ROOT, "content", "tactical-force-src", "texgen", "tf_dev.json")
MATS = os.path.join(ROOT, "content", "tactical-force", "scripts", "tf_dev.mat")


def of(ents, cls):
    return [e for e in ents if e.classname == cls]


class MapContentTests(unittest.TestCase):
    def setUp(self):
        self.ents = g.generate()

    def test_spawns_and_lights(self):
        self.assertEqual(len(of(self.ents, "info_player_start")), 1)
        self.assertGreaterEqual(len(of(self.ents, "info_player_deathmatch")), 2)
        self.assertEqual(len(of(self.ents, "light_environment")), 1)
        self.assertEqual(len(of(self.ents, "light")), len(g.LANE_Y))

    def test_nine_lanes_and_the_glass_entities(self):
        self.assertEqual(len(g.LANE_Y), 9)
        glass = of(self.ents, "func_breakable")
        self.assertEqual(len(glass), 2)
        for e in glass:
            self.assertEqual(e.keys["rendermode"], "2")  # texture: the engine's glass
            self.assertGreaterEqual(int(e.keys["health"]), 100000)
            self.assertEqual(e.keys["material"], "0")  # matGlass
        walls = of(self.ents, "func_wall")
        self.assertEqual(len(walls), 1)
        self.assertNotIn("rendermode", walls[0].keys)  # solid, render mode normal

    def test_world_has_the_glass_textured_pane(self):
        used = {f.texture for b in self.ents[0].brushes for f in b}
        self.assertIn("tf_dev_glass", used)

    def test_textures_are_known(self):
        with open(RECIPE, encoding="utf-8") as fp:
            data = json.load(fp)
        known = {t["name"] for t in data["textures"]} | set(data["specials"])
        used = {f.texture for e in self.ents for b in e.brushes for f in b}
        self.assertTrue(used <= known, used - known)

    def test_glass_texture_maps_to_the_glass_material(self):
        with open(MATS, encoding="utf-8") as fp:
            text = fp.read()
        i = text.index('"tf_dev_glass"')
        self.assertIn('"glass"', text[i:i + 120])

    def test_no_wad_key(self):
        self.assertNotIn("wad", self.ents[0].keys)

    def test_render_is_deterministic(self):
        self.assertEqual(g.render(), g.render())


class CommittedTests(unittest.TestCase):
    def test_committed_map_is_up_to_date(self):
        if not os.path.exists(COMMITTED):
            self.skipTest("map not generated yet")
        with tempfile.TemporaryDirectory() as d:
            self.assertEqual(g.main(["--out", COMMITTED, "--check"]), 0)


if __name__ == "__main__":
    unittest.main()
