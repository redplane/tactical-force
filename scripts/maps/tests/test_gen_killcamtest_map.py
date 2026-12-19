import json
import os
import unittest

import _path  # noqa: F401
import gen_killcamtest_map as g

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
COMMITTED = os.path.join(ROOT, "content", "tactical-force-src", "maps", "tf_killcamtest.map")
RECIPE = os.path.join(ROOT, "content", "tactical-force-src", "texgen", "tf_dev.json")


def of(ents, cls):
    return [e for e in ents if e.classname == cls]


class MapContentTests(unittest.TestCase):
    def setUp(self):
        self.ents = g.generate()

    def test_spawns_far_from_the_scene(self):
        spawns = of(self.ents, "info_player_deathmatch")
        self.assertGreaterEqual(len(spawns), 8)
        for e in spawns:
            x, y, z = (float(v) for v in e.keys["origin"].split())
            self.assertGreaterEqual(abs(y), 400)  # a respawn telefrags within 128 u; the staged scene lies at y -48
        self.assertEqual(len(of(self.ents, "info_player_start")), 1)

    def test_door_and_two_crates(self):
        doors = of(self.ents, "func_door")
        crates = of(self.ents, "func_breakable")
        self.assertEqual([d.keys["targetname"] for d in doors], ["tf_door"])
        self.assertEqual(sorted(c.keys["targetname"] for c in crates), ["tf_crate_a", "tf_crate_b"])
        self.assertEqual(doors[0].keys["wait"], "-1")  # stays open until used again

    def test_lights_and_a_cubemap(self):
        self.assertGreaterEqual(len(of(self.ents, "light")), 8)
        self.assertEqual(len(of(self.ents, "env_cubemap")), 1)

    def test_textures_are_known(self):
        with open(RECIPE, encoding="utf-8") as fp:
            data = json.load(fp)
        known = {t["name"] for t in data["textures"]} | set(data["specials"])
        used = {f.texture for e in self.ents for b in e.brushes for f in b}
        self.assertTrue(used <= known, used - known)

    def test_committed_map_is_up_to_date(self):
        with open(COMMITTED, "r", newline="") as fp:
            self.assertEqual(fp.read().replace("\r\n", "\n"), g.render())


if __name__ == "__main__":
    unittest.main()
