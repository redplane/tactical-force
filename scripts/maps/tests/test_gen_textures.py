import json
import os
import random
import tempfile
import time
import unittest

import _path  # noqa: F401
import gen_textures as gt

SIZE = 16


def spec(**kw):
    base = {"name": "tf_t", "pattern": "flat", "base": [100, 100, 100], "secondary": [10, 10, 10],
            "maps": ["diffuse", "norm", "gloss", "hmap"]}
    base.update(kw)
    return base


class TilingTests(unittest.TestCase):
    def test_all_patterns_are_deterministic_and_in_range(self):
        for pattern in gt.PATTERNS:
            h1, m1 = gt.height_field(pattern, 32, {}, random.Random(5))
            h2, m2 = gt.height_field(pattern, 32, {}, random.Random(5))
            self.assertEqual(h1, h2)
            for row in h1:
                for v in row:
                    self.assertTrue(0.0 <= v <= 1.0, (pattern, v))

    def test_patterns_wrap_smoothly(self):
        # the jump across the wrap seam must not be larger than the biggest jump inside the image
        for pattern in ("noise", "bricks", "tiles", "plates", "planks"):
            h, _ = gt.height_field(pattern, 64, {}, random.Random(1))
            n = len(h)
            inner = max(abs(h[y][x + 1] - h[y][x]) for y in range(n) for x in range(n - 1))
            seam = max(abs(h[y][0] - h[y][n - 1]) for y in range(n))
            self.assertLessEqual(seam, inner + 1e-9, pattern)
            inner_v = max(abs(h[y + 1][x] - h[y][x]) for y in range(n - 1) for x in range(n))
            seam_v = max(abs(h[0][x] - h[n - 1][x]) for x in range(n))
            self.assertLessEqual(seam_v, inner_v + 1e-9, pattern)

    def test_noise_cracks_branch(self):
        h, mask = gt.height_field("noise", 32, {"cracks": 3}, random.Random(2))
        self.assertTrue(any(v > 0 for row in mask for v in row))

    def test_unknown_pattern(self):
        with self.assertRaises(gt.RecipeError):
            gt.height_field("zigzag", 16, {}, random.Random(0))


class NormalTests(unittest.TestCase):
    def test_flat_height_is_straight_up(self):
        h = [[0.5] * 8 for _ in range(8)]
        for row in gt.normal_rows(h, 2.0, False):
            self.assertEqual(row[:3], bytes((128, 128, 255)))

    def test_slope_and_green_flip(self):
        h = [[x / 8.0 for x in range(8)] for _ in range(8)]  # rises towards +x (wraps at the seam)
        r = gt.normal_rows(h, 2.0, False)[4]
        self.assertLess(r[3 * 3], 128)  # R < 128 for a +x slope
        v = [[y / 8.0] * 8 for y in range(8)]  # rises towards +y
        down = gt.normal_rows(v, 2.0, False)[4][3 * 3 + 1]
        up = gt.normal_rows(v, 2.0, True)[4][3 * 3 + 1]
        self.assertLess(down, 128)
        self.assertGreater(up, 128)


class TextureTests(unittest.TestCase):
    def test_gloss_channels_follow_recipe(self):
        s = spec(gloss={"smoothness": 0.5, "metalness": 1.0, "ao_from_height": False, "specular": 0.25})
        ch, rows = gt.generate_texture(s, SIZE)["_gloss"]
        self.assertEqual(ch, 4)
        self.assertEqual(rows[0][:4], bytes((round(0.5 * 255), 255, 255, round(0.25 * 255))))

    def test_ao_from_height_lowers_ao(self):
        s = spec(pattern="bricks", gloss={"ao_from_height": True})
        _, rows = gt.generate_texture(s, 128)["_gloss"]
        aos = {row[i + 2] for row in rows for i in range(0, len(row), 4)}
        self.assertGreater(len(aos), 1)
        self.assertLess(min(aos), 255)

    def test_maps_selection_and_determinism(self):
        s = spec(maps=["diffuse", "hmap"])
        a = gt.generate_texture(s, SIZE)
        b = gt.generate_texture(s, SIZE)
        self.assertEqual(set(a), {"", "_hmap"})
        self.assertEqual(a, b)

    def test_tga_header(self):
        ch, rows = gt.generate_texture(spec(), SIZE)[""]
        data = gt.tga_bytes(SIZE, SIZE, ch, rows)
        self.assertEqual(data[2], 2)
        self.assertEqual(data[16], 24)
        self.assertEqual(data[17] & 0x20, 0x20)
        self.assertEqual(len(data), 18 + SIZE * SIZE * 3)
        ch4, rows4 = gt.generate_texture(spec(), SIZE)["_gloss"]
        d4 = gt.tga_bytes(SIZE, SIZE, ch4, rows4)
        self.assertEqual(d4[16], 32)
        self.assertEqual(d4[17] & 0x28, 0x28)
        with self.assertRaises(ValueError):
            gt.tga_bytes(1, 1, 2, [b"ab"])

    def test_recipe_errors(self):
        with self.assertRaises(gt.RecipeError):
            gt.validate_spec({"pattern": "flat"}, SIZE)
        with self.assertRaises(gt.RecipeError):
            gt.validate_spec(spec(name="a" * 16), SIZE)
        with self.assertRaises(gt.RecipeError):
            gt.validate_spec(spec(name="Bad-Name"), SIZE)
        with self.assertRaises(gt.RecipeError):
            gt.validate_spec(spec(pattern="nope"), SIZE)
        with self.assertRaises(gt.RecipeError):
            gt.validate_spec(spec(), 12)

    def test_specials_and_sky(self):
        ch, rows = gt.special_texture("clip")
        self.assertEqual((ch, len(rows)), (3, 16))
        with self.assertRaises(gt.RecipeError):
            gt.special_texture("nope")
        faces = gt.sky_faces({"name": "tf_sky", "size": 16, "zenith": [0, 0, 255], "horizon": [200, 200, 200],
                              "ground": [50, 50, 50]})
        self.assertEqual(set(faces), set(gt.SKY_SUFFIXES))
        with self.assertRaises(gt.RecipeError):
            gt.sky_faces({"name": "x", "size": 20, "zenith": [0, 0, 0], "horizon": [0, 0, 0], "ground": [0, 0, 0]})


class DriverTests(unittest.TestCase):
    def make_recipe(self, tmp):
        rdir = os.path.join(tmp, "recipes")
        os.makedirs(rdir)
        with open(os.path.join(rdir, "t.json"), "w", encoding="utf-8") as fp:
            json.dump({"size": SIZE, "textures": [spec()], "specials": ["null"],
                       "skies": [{"name": "tf_s", "size": 16, "zenith": [0, 0, 255],
                                  "horizon": [200, 200, 200], "ground": [50, 50, 50]}]}, fp)
        return rdir

    def test_run_skip_force_and_outputs(self):
        with tempfile.TemporaryDirectory() as tmp:
            rdir = self.make_recipe(tmp)
            out = os.path.join(tmp, "out")
            self.assertEqual(gt.run(rdir, out), (1, 0))
            self.assertTrue(os.path.exists(os.path.join(out, "textures", "tf_t_norm.tga")))
            self.assertTrue(os.path.exists(os.path.join(out, "textures", "null.tga")))
            self.assertTrue(os.path.exists(os.path.join(out, "gfx", "env", "tf_srt.tga")))
            first = open(os.path.join(out, "textures", "tf_t.tga"), "rb").read()
            self.assertEqual(gt.run(rdir, out), (0, 1))  # up to date: skipped
            self.assertEqual(gt.run(rdir, out, force=True), (1, 0))
            self.assertEqual(open(os.path.join(out, "textures", "tf_t.tga"), "rb").read(), first)
            # touching the recipe regenerates
            future = time.time() + 5
            os.utime(os.path.join(rdir, "t.json"), (future, future))
            self.assertEqual(gt.run(rdir, out), (1, 0))

    def test_empty_recipe_dir(self):
        with tempfile.TemporaryDirectory() as tmp:
            with self.assertRaises(gt.RecipeError):
                gt.run(tmp, os.path.join(tmp, "o"))

    def test_main_exit_codes(self):
        with tempfile.TemporaryDirectory() as tmp:
            rdir = self.make_recipe(tmp)
            self.assertEqual(gt.main(["--recipes", rdir, "--out", os.path.join(tmp, "o"), "--green-up"]), 0)
            self.assertEqual(gt.main(["--recipes", os.path.join(tmp, "missing"), "--out", tmp]), 2)


if __name__ == "__main__":
    unittest.main()
