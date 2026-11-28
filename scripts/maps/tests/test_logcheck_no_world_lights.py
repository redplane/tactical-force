import os
import tempfile
import unittest

import _path  # noqa: F401
import logcheck as lc

NO_LIGHTS = 'Dll loaded for game "Tactical Force 0.1"\nSpawn Server: fy_dust_c11\n'


class NoWorldLightsTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)

    def write(self, text, name="x.log"):
        path = os.path.join(self.tmp.name, name)
        with open(path, "w", encoding="latin-1") as fp:
            fp.write(text)
        return path

    def test_default_still_requires_world_lights(self):
        findings = lc.check_engine(self.write(NO_LIGHTS), "fy_dust_c11")
        self.assertEqual([f.rule for f in findings], [lc.WORLD_LIGHTS_REQUIRE])
        self.assertEqual(lc.main(["engine", self.write(NO_LIGHTS), "--map", "fy_dust_c11"]), 9)

    def test_opt_out_skips_only_the_world_lights_requirement(self):
        self.assertEqual(lc.check_engine(self.write(NO_LIGHTS), "fy_dust_c11", require_world_lights=False), [])
        self.assertEqual(lc.main(["engine", self.write(NO_LIGHTS), "--map", "fy_dust_c11", "--no-world-lights"]), 0)

    def test_opt_out_keeps_the_other_checks(self):
        findings = lc.check_engine(self.write("Host_Error: x\n"), "fy_dust_c11", require_world_lights=False)
        rules = {f.rule for f in findings}
        self.assertIn("Host_Error", rules)
        self.assertIn(lc.ENGINE_REQUIRE[0], rules)
        self.assertIn("map-load", rules)
        self.assertNotIn(lc.WORLD_LIGHTS_REQUIRE, rules)


if __name__ == "__main__":
    unittest.main()
