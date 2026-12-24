"""P15ck.3: tests of scripts\\assets\\tf_skies.py and of the manifest (no game, no pack needed).

Run:  python -I scripts\\assets\\tests\\test_tf_skies.py        (or: python -I -m unittest discover -s scripts\\assets\\tests -p "test_tf_skies.py")
"""
import hashlib
import importlib.util
import os
import re
import struct
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.dirname(HERE)
ROOT = os.path.dirname(os.path.dirname(ASSETS))
spec = importlib.util.spec_from_file_location("tf_skies", os.path.join(ASSETS, "tf_skies.py"))
tf = importlib.util.module_from_spec(spec)
spec.loader.exec_module(tf)

MANIFEST = os.path.join(ASSETS, "tf-skies.tsv")
CATALOGUE = os.path.join(ROOT, "game", "primext", "game_shared", "tf_weather_skies.cpp")


def tga(width, height, pixels_bgr_top_down, kind="raw24", top_left=False, upper=False):
    """Builds a TGA: kind raw24, raw32 or rle24."""
    bpp = 32 if kind == "raw32" else 24
    desc = 0x20 if top_left else 0
    if kind == "raw32":
        desc |= 8
    head = struct.pack("<BBBHHBHHHHBB", 0, 0, 10 if kind == "rle24" else 2, 0, 0, 0, 0, 0, width, height, bpp, desc)
    rows = [pixels_bgr_top_down[y * width:(y + 1) * width] for y in range(height)]
    if not top_left:
        rows.reverse()
    flat = [px for row in rows for px in row]
    if kind == "rle24":
        body = b""
        for px in flat:
            body += bytes([0x80]) + bytes(px)  # one run packet of length 1 each
        return head + body
    if kind == "raw32":
        return head + b"".join(bytes(px) + b"\xff" for px in flat)
    return head + b"".join(bytes(px) for px in flat)


def bmp24(width, height, pixels_bgr_top_down):
    stride = (width * 3 + 3) & ~3
    rows = []
    for y in range(height):
        row = b"".join(bytes(p) for p in pixels_bgr_top_down[y * width:(y + 1) * width])
        rows.append(row + b"\0" * (stride - len(row)))
    rows.reverse()
    data = b"".join(rows)
    head = b"BM" + struct.pack("<IHHI", 54 + len(data), 0, 0, 54) + struct.pack("<IiiHHIIiiII", 40, width, height, 1, 24, 0, len(data), 0, 0, 0, 0)
    return head + data


PIX = [(1, 2, 3), (4, 5, 6), (7, 8, 9), (10, 11, 12)]  # 2x2, top-down: row0 = px0 px1, row1 = px2 px3


class Readers(unittest.TestCase):
    def check(self, got):
        w, h, rows = got
        self.assertEqual((w, h), (2, 2))
        self.assertEqual(rows, [bytes(PIX[0]) + bytes(PIX[1]), bytes(PIX[2]) + bytes(PIX[3])])

    def test_tga_type2_bottom_left(self):
        self.check(tf.read_tga(tga(2, 2, PIX)))

    def test_tga_type2_top_left(self):
        self.check(tf.read_tga(tga(2, 2, PIX, top_left=True)))

    def test_tga_type10_rle(self):
        self.check(tf.read_tga(tga(2, 2, PIX, "rle24")))

    def test_tga_rle_raw_packet(self):
        data = tga(2, 2, PIX)[:18] + bytes([0x03]) + b"".join(bytes(p) for p in [PIX[2], PIX[3], PIX[0], PIX[1]])
        data = bytearray(data)
        data[2] = 10
        self.check(tf.read_tga(bytes(data)))

    def test_tga_32bit(self):
        self.check(tf.read_tga(tga(2, 2, PIX, "raw32")))

    def test_tga_rejects_unknown_type(self):
        bad = bytearray(tga(2, 2, PIX))
        bad[2] = 3
        with self.assertRaises(tf.SkyError):
            tf.read_tga(bytes(bad))

    def test_tga_rejects_truncated(self):
        with self.assertRaises(tf.SkyError):
            tf.read_tga(tga(2, 2, PIX)[:-3])

    def test_bmp24_bottom_up(self):
        self.check(tf.read_bmp(bmp24(2, 2, PIX)))

    def test_bmp_rejects_other_depth(self):
        bad = bytearray(bmp24(2, 2, PIX))
        bad[28] = 8
        with self.assertRaises(tf.SkyError):
            tf.read_bmp(bytes(bad))

    def test_archive_faces_are_turned_back(self):
        rows = [bytes(PIX[0]) + bytes(PIX[1]), bytes(PIX[2]) + bytes(PIX[3])]
        # the four side faces: rotated 180 degrees; up and down: flipped horizontally
        self.assertEqual(tf.fix_archive_face("ft", rows), [bytes(PIX[3]) + bytes(PIX[2]), bytes(PIX[1]) + bytes(PIX[0])])
        self.assertEqual(tf.fix_archive_face("up", rows), [bytes(PIX[1]) + bytes(PIX[0]), bytes(PIX[3]) + bytes(PIX[2])])
        self.assertEqual(tf.fix_archive_face("dn", rows), tf.flip_horizontal(rows))
        for side in ("bk", "lf", "rt"):
            self.assertEqual(tf.fix_archive_face(side, rows), tf.rot180(rows))
        self.assertEqual(tf.rot180(tf.rot180(rows)), rows)

    def test_writer_header_is_24_bit_uncompressed(self):
        out = tf.write_tga24(2, 2, [bytes(PIX[0]) + bytes(PIX[1]), bytes(PIX[2]) + bytes(PIX[3])])
        self.assertEqual(out[2], 2)
        self.assertEqual(out[16], 24)
        self.assertEqual(out[17] & 0x20, 0)  # bottom-left origin
        self.assertEqual(struct.unpack_from("<HH", out, 12), (2, 2))
        self.assertEqual(len(out), 18 + 12)
        self.check(tf.read_tga(out))


def sha(data):
    return hashlib.sha256(data).hexdigest()


class Install(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.pack = os.path.join(self.tmp.name, "pack")
        self.dest = os.path.join(self.tmp.name, "game")
        self.unpack = os.path.join(self.tmp.name, "unpack")
        os.makedirs(os.path.join(self.pack, "skies", "1"))
        os.makedirs(self.dest)
        self.rows = []
        kinds = {"bk": "raw24", "dn": "raw32", "ft": "rle24", "lf": "raw24", "rt": "raw24", "up": "raw24"}
        for side in tf.SIDES:
            name = "aaa%s.%s" % (side, "TGA" if side == "up" else "tga")  # an upper-case extension
            data = tga(2, 2, PIX, kinds[side])
            with open(os.path.join(self.pack, "skies", "1", name), "wb") as f:
                f.write(data)
            self.rows.append("tf_aaa\t%s\tskies\\1\\aaa%s.tga\t%s" % (side, side, sha(data)))
        self.manifest = os.path.join(self.tmp.name, "m.tsv")
        self.write_manifest(self.rows)

    def write_manifest(self, rows):
        with open(self.manifest, "w", encoding="utf-8") as f:
            f.write("# test\n" + "\n".join(rows) + "\n")

    def run_install(self, sevenzip=""):
        return tf.run("install", self.manifest, self.pack, self.dest, sevenzip, self.unpack)

    def target(self, side):
        return os.path.join(self.dest, "gfx", "env", "tf_aaa%s.tga" % side)

    def test_installs_all_six_as_24_bit(self):
        self.assertEqual(self.run_install(), 0)
        for side in tf.SIDES:
            data = open(self.target(side), "rb").read()
            self.assertEqual((data[2], data[16]), (2, 24))
            self.assertEqual(tf.read_tga(data)[2][0], bytes(PIX[0]) + bytes(PIX[1]))

    def test_rerun_keeps_everything(self):
        self.run_install()
        stamp = os.path.getmtime(self.target("bk"))
        self.assertEqual(self.run_install(), 0)
        self.assertEqual(os.path.getmtime(self.target("bk")), stamp)

    def test_never_overwrites_an_existing_file(self):
        os.makedirs(os.path.join(self.dest, "gfx", "env"))
        with open(self.target("bk"), "wb") as f:
            f.write(b"mine")
        self.assertEqual(self.run_install(), 0)
        self.assertEqual(open(self.target("bk"), "rb").read(), b"mine")
        self.assertTrue(os.path.isfile(self.target("up")))
        self.assertEqual([n for n in os.listdir(os.path.dirname(self.target("bk"))) if n.endswith(".tmp")], [])

    def test_hash_mismatch_skips_the_sky_and_exits_6(self):
        self.write_manifest([r.replace(r.split("\t")[3], "0" * 64) if "\tup\t" in r else r for r in self.rows])
        self.assertEqual(self.run_install(), tf.EXIT_MISMATCH)
        self.assertFalse(os.path.exists(os.path.join(self.dest, "gfx", "env")) and any(os.listdir(os.path.join(self.dest, "gfx", "env"))))

    def test_missing_source_skips_the_sky_and_exits_7(self):
        os.remove(os.path.join(self.pack, "skies", "1", "aaabk.tga"))
        self.assertEqual(self.run_install(), tf.EXIT_MISSING)
        self.assertFalse(os.path.exists(self.target("up")))  # all or nothing

    def test_one_bad_sky_does_not_stop_the_others(self):
        other = [r.replace("tf_aaa", "tf_bbb") for r in self.rows]
        bad = [r.replace(r.split("\t")[3], "1" * 64) if "\tbk\t" in r else r for r in other]
        self.write_manifest(bad + self.rows)
        self.assertEqual(self.run_install(), tf.EXIT_MISMATCH)
        self.assertTrue(os.path.isfile(self.target("bk")))
        self.assertFalse(os.path.exists(os.path.join(self.dest, "gfx", "env", "tf_bbbbk.tga")))

    def test_missing_pack_folder_exits_5(self):
        self.assertEqual(tf.run("install", self.manifest, os.path.join(self.tmp.name, "nope"), self.dest, "", self.unpack), tf.EXIT_FOLDER)

    def test_no_7zip_skips_only_the_archive_skies(self):
        rar = os.path.join(self.pack, "hi.rar")
        with open(rar, "wb") as f:
            f.write(b"rar")
        extra = ["tf_hi\trar\thi.rar\t%s" % sha(b"rar")] + ["tf_hi\t%s\thi.rar|mdtsky%s.bmp\t%s" % (s, s.upper(), "2" * 64) for s in tf.SIDES]
        self.write_manifest(self.rows + extra)
        self.assertEqual(self.run_install(""), 0)
        self.assertEqual(self.run_install(os.path.join(self.tmp.name, "no-7z.exe")), 0)
        self.assertTrue(os.path.isfile(self.target("bk")))
        self.assertFalse(os.path.exists(os.path.join(self.dest, "gfx", "env", "tf_hibk.tga")))

    def test_verify_writes_nothing(self):
        self.assertEqual(tf.run("verify", self.manifest, self.pack, self.dest, "", self.unpack), 0)
        self.assertEqual(os.listdir(self.dest), [])

    def test_invalid_manifest_is_refused(self):
        self.write_manifest(self.rows[:5])
        with self.assertRaises(tf.SkyError) as c:
            tf.load_manifest(self.manifest)
        self.assertEqual(c.exception.code, tf.EXIT_MANIFEST)
        self.write_manifest(["tf_aaa\tbk\tonly three columns"])
        with self.assertRaises(tf.SkyError):
            tf.load_manifest(self.manifest)

    def test_cli_usage_exit_1(self):
        self.assertEqual(tf.main(["install", "--manifest", self.manifest, "--pack", self.pack]), tf.EXIT_USAGE)
        self.assertEqual(tf.main(["bogus"]), tf.EXIT_USAGE)


class Manifest(unittest.TestCase):
    def test_every_catalogue_slot_has_six_faces_and_no_slot_is_extra(self):
        slots = tf.load_manifest(MANIFEST)  # raises when a slot lacks a face
        text = open(CATALOGUE, encoding="utf-8").read()
        cat = re.findall(r'\{\s*"(tf_[a-z0-9]+)"\s*,\s*Pool::\w+\s*,\s*(?:true|false)\s*,\s*(?:true|false)\s*,\s*(\d+)\s*\}', text)
        self.assertGreaterEqual(len(cat), 14)
        self.assertEqual(sorted(n for n, _ in cat), sorted(slots))
        self.assertEqual(len(set(n for n, _ in cat)), len(cat))

    def test_archive_slots_have_the_archive_row_and_the_catalogue_says_1024(self):
        slots = tf.load_manifest(MANIFEST)
        text = open(CATALOGUE, encoding="utf-8").read()
        cat = dict(re.findall(r'\{\s*"(tf_[a-z0-9]+)"\s*,\s*Pool::\w+\s*,\s*(?:true|false)\s*,\s*(?:true|false)\s*,\s*(\d+)\s*\}', text))
        for slot, entry in slots.items():
            self.assertEqual(entry["rar"] is not None, cat[slot] == "1024", slot)

    def test_hashes_are_hex_and_sources_are_relative(self):
        for entry in tf.load_manifest(MANIFEST).values():
            rows = list(entry["faces"].values()) + ([entry["rar"]] if entry["rar"] else [])
            for source, h in rows:
                self.assertRegex(h, r"^[0-9a-f]{64}$")
                self.assertFalse(os.path.isabs(source.split("|")[0]) or ".." in source)

    def test_no_image_is_committed_next_to_the_manifest(self):
        for n in os.listdir(ASSETS):
            self.assertFalse(n.lower().endswith((".tga", ".bmp", ".rar", ".jpg")), n)


if __name__ == "__main__":
    unittest.main()
