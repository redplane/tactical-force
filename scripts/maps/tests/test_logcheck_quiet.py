import os
import tempfile
import unittest

import _path  # noqa: F401
import logcheck as lc

QUIET_OK = "Xash3D FWGS 0.21\nGame started at Dec17 2026 [13:36.32]\nSDL: [Error] Unknown sensor type\n"


class QuietLogTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)

    def write(self, text, name="x.log"):
        path = os.path.join(self.tmp.name, name)
        with open(path, "w", encoding="latin-1") as fp:
            fp.write(text)
        return path

    def test_quiet_log_needs_no_map_load_or_world_lights(self):
        self.assertEqual(lc.check_engine(self.write(QUIET_OK), "de_dust2_cz", quiet=True), [])
        self.assertEqual(lc.main(["engine", self.write(QUIET_OK), "--map", "de_dust2_cz", "--quiet"]), 0)

    def test_the_default_still_demands_them(self):
        self.assertEqual(lc.main(["engine", self.write(QUIET_OK), "--map", "de_dust2_cz"]), 9)

    def test_quiet_log_fails_on_an_error_or_a_crash(self):
        for bad in ("Host_Error: x\n", "Sys_Error: x\n", "Crash: address 0x0, code 0xc0000005\n"):
            findings = lc.check_engine(self.write(QUIET_OK + bad), "de_dust2_cz", quiet=True)
            self.assertEqual(len(findings), 1, bad)
            self.assertEqual(findings[0].severity, "error")

    def test_quiet_log_fails_when_the_game_never_started(self):
        findings = lc.check_engine(self.write("nothing\n"), "de_dust2_cz", quiet=True)
        self.assertEqual([f.rule for f in findings], lc.QUIET_REQUIRE)


if __name__ == "__main__":
    unittest.main()
