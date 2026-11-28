import os
import tempfile
import unittest

import _path  # noqa: F401
import logcheck as lc

GOOD_ENGINE = (
    'Dll loaded for game "Tactical Force 0.1"\n'
    "Spawn Server: tf_lighttest\n"
    "3 world lights\n"
    "Unable to find tf_dev_bricks.mip\n"
    "Unable to find sky.mip\n"
    "SDL: [Error] Unknown sensor type\n"
)


class ScanTests(unittest.TestCase):
    def test_each_compile_pattern_has_a_line_number(self):
        lines = ["ok", "Fatal Error: x", "=== LEAK in hull 1 ===", 'Texture "abc" failed to load',
                 "MAX_MAP_FACES limit exceeded"]
        findings = lc.scan("\n".join(lines), lc.COMPILE_ERRORS, [])
        self.assertEqual([f.line_no for f in findings], [2, 3, 4, 5])

    def test_each_engine_pattern(self):
        for text in ("Host_Error: boom", "Custom renderer disabled", "Mod_LoadCubemaps: funny lump size",
                     "GL_RenderCubemap: failed to allocate cubemap", "COM_LoadMaterials: unknown material token x",
                     "COM_LoadMaterials: found 1", "COM_LoadMaterials: EOF"):
            self.assertEqual(len(lc.scan(text, lc.ENGINE_ERRORS, lc.ENGINE_ALLOW)), 1, text)

    def test_allowed_lines_are_not_reported(self):
        self.assertEqual(lc.scan("Unable to find tf_x.mip\nUnable to find clip.mip", [r"Unable to find"],
                                 lc.ENGINE_ALLOW), [])

    def test_warning_severity(self):
        f = lc.scan("couldn't load grassinfo", lc.ENGINE_WARNINGS, [], "warning")
        self.assertEqual(f[0].severity, "warning")


class FileTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)

    def write(self, text, name="x.log"):
        path = os.path.join(self.tmp.name, name)
        with open(path, "w", encoding="latin-1") as fp:
            fp.write(text)
        return path

    def test_engine_pass(self):
        errors = [f for f in lc.check_engine(self.write(GOOD_ENGINE), "tf_lighttest") if f.severity == "error"]
        self.assertEqual(errors, [])

    def test_engine_missing_required_and_map(self):
        findings = lc.check_engine(self.write("Spawn Server: other\n"), "tf_lighttest")
        rules = {f.rule for f in findings}
        self.assertIn(lc.ENGINE_REQUIRE[0], rules)
        self.assertIn(lc.ENGINE_REQUIRE[1], rules)
        self.assertIn("map-load", rules)

    def test_engine_error_and_grass_warning(self):
        findings = lc.check_engine(self.write(GOOD_ENGINE + "Host_Error: x\ncouldn't load grassinfo\n"),
                                   "tf_lighttest")
        sev = sorted(f.severity for f in findings)
        self.assertEqual(sev, ["error", "warning"])

    def test_client_mode_uses_status_line(self):
        client_log = 'Dll loaded for game "Tactical Force 0.1"\nmap: tf_lighttest at -1 x\n3 world lights\n'
        path = self.write(client_log, "c.log")
        self.assertEqual([f for f in lc.check_engine(path, "tf_lighttest", client=True) if f.severity == "error"], [])
        self.assertTrue(lc.check_engine(path, "tf_lighttest", client=False))
        self.assertEqual(lc.main(["engine", path, "--map", "tf_lighttest", "--client"]), 0)

    def test_compile_clean_and_leak(self):
        self.assertEqual(lc.check_compile(self.write("fine\n")), [])
        self.assertEqual(len(lc.check_compile(self.write("=== LEAK in hull 0 ===\n", "l.log"))), 1)

    def test_main_exit_codes(self):
        self.assertEqual(lc.main(["compile", self.write("fine\n")]), 0)
        self.assertEqual(lc.main(["compile", self.write("Fatal Error: x\n", "f.log")]), 9)
        self.assertEqual(lc.main(["engine", self.write(GOOD_ENGINE, "e.log"), "--map", "tf_lighttest"]), 0)
        self.assertEqual(lc.main(["engine", self.write("nothing\n", "n.log"), "--map", "tf_lighttest"]), 9)
        self.assertEqual(lc.main(["compile", os.path.join(self.tmp.name, "missing.log")]), 2)
        with self.assertRaises(SystemExit):
            lc.main(["engine", self.write(GOOD_ENGINE, "e2.log")])


if __name__ == "__main__":
    unittest.main()
