import json
import os
import tempfile
import unittest

import _path  # noqa: F401
import gen_lighttest_map as g

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
COMMITTED = os.path.join(ROOT, "content", "tactical-force-src", "maps", "tf_lighttest.map")
RECIPE = os.path.join(ROOT, "content", "tactical-force-src", "texgen", "tf_dev.json")


def of(ents, cls):
    return [e for e in ents if e.classname == cls]


class MapContentTests(unittest.TestCase):
    def setUp(self):
        self.ents = g.generate()

    def test_entity_counts(self):
        self.assertEqual(len(of(self.ents, "info_player_start")), 1)
        self.assertEqual(len(of(self.ents, "info_player_deathmatch")), 2)
        self.assertEqual(len(of(self.ents, "light_environment")), 1)
        self.assertEqual(len(of(self.ents, "env_dynlight")), 2)
        self.assertEqual(len(of(self.ents, "env_cubemap")), 3)
        self.assertEqual(len(of(self.ents, "func_physbox")), 6)
        buttons = of(self.ents, "func_button")
        self.assertEqual(len(buttons), 1)
        self.assertEqual(buttons[0].keys["target"], "dyn_omni")

    def test_projected_light(self):
        spots = [e for e in of(self.ents, "env_dynlight") if float(e.keys["scale"]) > 0]
        self.assertEqual(len(spots), 1)
        self.assertEqual(spots[0].keys["rendermode"], "1")

    def test_no_wad_key(self):
        self.assertNotIn("wad", self.ents[0].keys)

    def test_textures_are_known(self):
        with open(RECIPE, encoding="utf-8") as fp:
            data = json.load(fp)
        known = {t["name"] for t in data["textures"]} | set(data["specials"])
        used = {f.texture for e in self.ents for b in e.brushes for f in b}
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
