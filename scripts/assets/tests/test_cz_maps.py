"""P15by.1 tests for cz_maps.py. Throw-away temp folders only: never D:\\Games, never the CZ install, never the network."""
import hashlib
import io
import os
import struct
import sys
import tempfile
import unittest
from contextlib import redirect_stderr, redirect_stdout

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import cz_maps as cz  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
REAL_MANIFEST = os.path.join(HERE, "..", "cz-maps.tsv")


def sha(b):
    return hashlib.sha256(b).hexdigest()


def rd(path):
    with open(path, "rb") as f:
        return f.read()


def write(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(data)
    return path


def make_bsp(entities="", textures=(), version=30):
    """textures: (name, embedded) pairs; the miptex lump holds one header per texture, offsets[0] 0 when external."""
    ents = entities.encode("latin-1") + b"\0"
    n = len(textures)
    tex = struct.pack("<i", n) + b"".join(struct.pack("<i", 4 + 4 * n + 40 * i) for i in range(n))
    for name, embedded in textures:
        tex += name.encode("latin-1").ljust(16, b"\0") + struct.pack("<II", 16, 16) + struct.pack("<IIII", 99 if embedded else 0, 0, 0, 0)
    base = 4 + 8 * 15
    lumps = [(base, len(ents)), (0, 0), (base + len(ents), len(tex))] + [(0, 0)] * 12
    head = struct.pack("<i", version) + b"".join(struct.pack("<ii", o, l) for o, l in lumps)
    return head + ents + tex


def make_wad(names, magic=b"WAD3"):
    dirofs = 12
    d = b"".join(struct.pack("<iiibbH", 0, 0, 0, 0x43, 0, 0) + n.encode("latin-1").ljust(16, b"\0") for n in names)
    return magic + struct.pack("<ii", len(names), dirofs) + d


def make_mdl(numseqgroups=1, numtextures=4):
    b = bytearray(300)
    b[0:4] = b"IDST"
    struct.pack_into("<i", b, 172, numseqgroups)
    struct.pack_into("<i", b, 180, numtextures)
    return bytes(b)


def make_pwf(name, count=3):
    b = bytearray(80 + 204 * count)
    b[0:7] = b"PODWAY!"
    struct.pack_into("<ii", b, 8, 7, count)
    b[16:16 + len(name)] = name.encode()
    return bytes(b)


class Parsers(unittest.TestCase):
    def test_read_entities_bsp30(self):
        ents = cz.read_entities(make_bsp('{ "classname" "worldspawn" "skyname" "des" }\n{ "classname" "env_sprite" "model" "sprites/x.spr" }'))
        self.assertEqual(ents[0]["skyname"], "des")
        self.assertEqual(ents[1]["model"], "sprites/x.spr")

    def test_read_entities_bad_version(self):
        with self.assertRaises(ValueError):
            cz.read_entities(make_bsp("{ }", version=29))

    def test_read_entities_lump_out_of_range(self):
        b = bytearray(make_bsp("{ }"))
        struct.pack_into("<ii", b, 4, 10, 1 << 20)
        with self.assertRaises(ValueError):
            cz.read_entities(bytes(b))
        with self.assertRaises(ValueError):
            cz.read_entities(b"\x1e\0\0\0")

    def test_external_textures(self):
        self.assertEqual(cz.external_textures(make_bsp("", [("AAA", False), ("bbb", True), ("ccc", False)])), ["aaa", "ccc"])

    def test_external_textures_negative_offset_and_bounds(self):
        b = bytearray(make_bsp("", [("a", False), ("b", False)]))
        _, _ = struct.unpack_from("<ii", b, 4 + 16)
        ofs = struct.unpack_from("<i", b, 4 + 16)[0]
        struct.pack_into("<i", b, ofs + 4, -1)
        self.assertEqual(cz.external_textures(bytes(b)), ["b"])
        struct.pack_into("<i", b, ofs + 8, 1 << 20)
        with self.assertRaises(ValueError):
            cz.external_textures(bytes(b))

    def test_wad_names_wad3_and_wad2(self):
        self.assertEqual(cz.wad_names(make_wad(["Sand", "rock"])), {"sand", "rock"})
        self.assertEqual(cz.wad_names(make_wad(["x"], b"WAD2")), {"x"})

    def test_wad_names_not_a_wad_and_truncated(self):
        self.assertEqual(cz.wad_names(b"JUNKJUNKJUNKJUNK"), set())
        with self.assertRaises(ValueError):
            cz.wad_names(make_wad(["a", "b"])[:-10])

    def test_entity_resources_normalisation(self):
        ents = [{"model": "Models\\Foo.mdl"}, {"message": "ambience\\Wind.WAV"}, {"message": "/ambience/x.wav"},
                {"message": "!SENTENCE"}, {"model": "*12"}, {"model": "sprites/glow.spr"}, {"wad": "a.wad"}, {"message": "sound/y.wav"}]
        got = cz.entity_resources(ents)
        self.assertEqual(got, {"Models/Foo.mdl", "sound/ambience\\Wind.WAV".replace("\\", "/"), "sound/ambience/x.wav", "sprites/glow.spr", "sound/y.wav"})

    def test_studio_companions(self):
        self.assertEqual(cz.studio_companions(make_mdl(1, 0), "models/orange.mdl"), ["models/orangeT.mdl"])
        self.assertEqual(cz.studio_companions(make_mdl(3, 4), "models/h.mdl"), ["models/h01.mdl", "models/h02.mdl"])
        self.assertEqual(cz.studio_companions(make_mdl(1, 4), "models/n.mdl"), [])
        self.assertEqual(cz.studio_companions(b"NOPE" + bytes(300), "models/n.mdl"), [])

    def test_check_pwf(self):
        self.assertEqual(cz.check_pwf(make_pwf("cs_x", 3), "CS_X"), 3)
        cases = {"bad magic": lambda b: b.__setitem__(slice(0, 7), b"XXXXXXX"),
                 "bad version": lambda b: struct.pack_into("<i", b, 8, 6),
                 "zero": lambda b: struct.pack_into("<i", b, 12, 0),
                 "over": lambda b: struct.pack_into("<i", b, 12, 1025)}
        for label, mutate in cases.items():
            b = bytearray(make_pwf("cs_x"))
            mutate(b)
            with self.assertRaises(ValueError, msg=label):
                cz.check_pwf(bytes(b), "cs_x")
        with self.assertRaises(ValueError):
            cz.check_pwf(make_pwf("cs_x") + b"x", "cs_x")
        with self.assertRaises(ValueError):
            cz.check_pwf(make_pwf("cs_y"), "cs_x")
        with self.assertRaises(ValueError):
            cz.check_pwf(b"short", "cs_x")


class Selection(unittest.TestCase):
    def test_select_maps_rule(self):
        got = cz.select_maps(["As_Oilrig", "de_a", "DE_B", "de_nopwf"], ["Waypoints/as_oilrig.pwf", "Waypoints/de_A.pwf", "Waypoints/de_b.pwf",
                                                                       "Waypoints/orphan.pwf", "README.md"], {"as_oilrig"})
        self.assertEqual(got, ["de_a", "de_b"])

    def test_pinned_destinations(self):
        text = ('rem call :row "a" "maps\\x.bsp" 00\n  call :row "%CS%\\decals.wad" "decals.wad" ' + "a" * 64 + "\n"
                'call :repair "s" "sound\\r.wav" ' + "b" * 64 + " " + "c" * 64 + '\ncall :convert "s" "sound\\v.wav" ' + "d" * 64 + " " + "e" * 64 +
                '\ncall :check "%Z%\\maps\\q.bsp" ' + "f" * 64 + "\n")
        self.assertEqual(cz.pinned_destinations(text), {"decals.wad", "sound/r.wav", "sound/v.wav"})
        self.assertEqual(cz.pinned_rows(text)["sound/r.wav"], "c" * 64)

    def test_safe_dest(self):
        for good in ("maps/a.bsp", "gfx/env/skyup.tga", "models/p/a.mdl", "sprites/a.spr", "sound/a/b.wav", "cs_dust.wad"):
            self.assertTrue(cz.safe_dest(good), good)
        for bad in ("../x", "C:/x", "/abs", "bin/x.dll", "maps/../x", "maps\\x", "", "maps//x", "x.dll", "gfx/other/x.tga"):
            self.assertFalse(cz.safe_dest(bad), bad)


class Manifest(unittest.TestCase):
    def tmp(self, text):
        t = tempfile.mkdtemp()
        self.addCleanup(lambda: __import__("shutil").rmtree(t, ignore_errors=True))
        return write(os.path.join(t, "m.tsv"), text.encode())

    def test_round_trip(self):
        rows = [cz.Row("m", "file", "maps/m.bsp", "a" * 64), cz.Row("m", "gap", "sound/x.wav", "missing"), cz.Row("m", "dep", "x.wad", "b" * 64)]
        p = os.path.join(tempfile.mkdtemp(), "m.tsv")
        cz.write_manifest(rows, {"sypb_commit": "abc"}, p)
        header, back = cz.read_manifest(p)
        self.assertEqual(back, rows)
        self.assertEqual(header["sypb_commit"], "abc")

    def test_rejects_bad_rows(self):
        h = "a" * 64
        bad = ["m\tweird\tmaps/m.bsp\t%s\n" % h, "m\tfile\tmaps/m.bsp\tnothex\n", "m\tfile\t../m.bsp\t%s\n", "m\tgap\tsound/x.wav\tlater\n",
               "m\tfile\tmaps/m.bsp\n", "M\tfile\tmaps/m.bsp\t%s\n" % h,
               "m\tfile\tx.wad\t%s\nn\tfile\tX.wad\t%s\n" % (h, "b" * 64)]
        for text in bad:
            with self.assertRaises(ValueError, msg=text):
                cz.read_manifest(self.tmp(text.replace("%s", h) if "%s" in text else text))

    def test_same_path_same_hash_is_fine(self):
        h = "a" * 64
        header, rows = cz.read_manifest(self.tmp("m\tfile\tx.wad\t%s\nn\tfile\tx.wad\t%s\n# comment\n\n" % (h, h)))
        self.assertEqual(len(rows), 2)


class InstallBase(unittest.TestCase):
    def setUp(self):
        self.t = tempfile.mkdtemp()
        self.addCleanup(lambda: __import__("shutil").rmtree(self.t, ignore_errors=True))
        self.cz = os.path.join(self.t, "cz")
        self.wp = os.path.join(self.t, "wp")
        self.dst = os.path.join(self.t, "dst")
        os.makedirs(self.dst)
        self.log = []

    def src(self, rel, data):
        write(os.path.join(self.cz, rel), data)
        return sha(data)

    def pwf(self, m):
        data = make_pwf(m)
        write(os.path.join(self.wp, m + ".pwf"), data)
        return sha(data)

    def unit(self, m, extra=()):
        rows = [cz.Row(m, "file", "maps/%s.bsp" % m, self.src("maps/%s.bsp" % m, ("bsp " + m).encode())),
                cz.Row(m, "pwf", "maps/%s.pwf" % m, self.pwf(m))]
        return rows + list(extra)

    def run_install(self, rows):
        return cz.install(rows, self.cz, self.wp, self.dst, out=self.log.append)

    def has(self, rel):
        return os.path.exists(os.path.join(self.dst, rel))


class Install(InstallBase):
    def test_all_or_nothing(self):
        shared = self.src("shared.wad", b"w")
        a = self.unit("a", [cz.Row("a", "file", "shared.wad", shared), cz.Row("a", "file", "models/gone.mdl", "c" * 64)])
        b = self.unit("b", [cz.Row("b", "file", "shared.wad", shared)])
        res = self.run_install(a + b)
        self.assertEqual(res.installed_maps, ["b"])
        self.assertIn("a", res.skipped)
        self.assertTrue(res.missing)
        self.assertFalse(self.has("maps/a.bsp") or self.has("maps/a.pwf") or self.has("models/gone.mdl"))
        self.assertTrue(self.has("maps/b.bsp") and self.has("maps/b.pwf") and self.has("shared.wad"))
        self.assertEqual(res.copied, 3)           # b.bsp, b.pwf, shared.wad once

    def test_hash_mismatch(self):
        rows = self.unit("a")
        rows[0] = cz.Row("a", "file", "maps/a.bsp", "e" * 64)
        res = self.run_install(rows)
        self.assertTrue(res.mismatch)
        self.assertEqual(res.installed_maps, [])
        self.assertFalse(self.has("maps/a.pwf"))
        rows = self.unit("a")
        mf = os.path.join(self.t, "m.tsv")
        cz.write_manifest([cz.Row("a", "file", "maps/a.bsp", "e" * 64), rows[1]], {}, mf)
        with redirect_stdout(io.StringIO()):
            code = cz.main(["install", "--manifest", mf, "--cz", self.cz, "--waypoints", self.wp, "--dest", self.dst])
        self.assertEqual(code, cz.EXIT_MISMATCH)

    def test_present_and_kept(self):
        rows = self.unit("a", [cz.Row("a", "file", "x.wad", self.src("x.wad", b"x"))])
        write(os.path.join(self.dst, "maps/a.bsp"), b"bsp a")                    # same content as the source
        write(os.path.join(self.dst, "x.wad"), b"hand edited")                   # different content
        before = os.path.getmtime(os.path.join(self.dst, "maps/a.bsp"))
        res = self.run_install(rows)
        self.assertEqual(res.present, 1)
        self.assertEqual(res.kept, ["x.wad"])
        self.assertEqual(rd(os.path.join(self.dst, "x.wad")), b"hand edited")
        self.assertEqual(os.path.getmtime(os.path.join(self.dst, "maps/a.bsp")), before)
        self.assertEqual(res.installed_maps, ["a"])

    def test_dep_rows(self):
        rows = self.unit("a", [cz.Row("a", "dep", "cs_dust.wad", "a" * 64)])
        res = self.run_install(rows)
        self.assertEqual(res.dep_missing, ["a: cs_dust.wad"])
        self.assertEqual(res.installed_maps, ["a"])
        self.assertFalse(self.has("cs_dust.wad"))
        write(os.path.join(self.dst, "cs_dust.wad"), b"other")
        res = self.run_install(rows)
        self.assertEqual(res.dep_missing, [])
        self.assertEqual(rd(os.path.join(self.dst, "cs_dust.wad")), b"other")     # never overwritten

    def test_gap_rows_are_counted_not_copied(self):
        res = self.run_install(self.unit("a", [cz.Row("a", "gap", "sound/x.wav", "missing")]))
        self.assertEqual(res.gaps, 1)
        self.assertFalse(self.has("sound/x.wav"))

    def test_missing_pwf_names_fetch(self):
        rows = self.unit("a")
        os.remove(os.path.join(self.wp, "a.pwf"))
        res = self.run_install(rows)
        self.assertTrue(res.missing)
        self.assertIn("cz_maps.py fetch", res.skipped["a"])
        self.assertFalse(self.has("maps/a.bsp"))

    def test_never_writes_outside_dest(self):
        rows = [cz.Row("a", "file", "maps/../../evil.bsp", "a" * 64)]
        with self.assertRaises(ValueError):
            self.run_install(rows)
        mf = os.path.join(self.t, "m.tsv")
        with open(mf, "w") as f:
            f.write("a\tfile\tmaps/../../evil.bsp\t%s\n" % ("a" * 64))
        with redirect_stderr(io.StringIO()):
            code = cz.main(["install", "--manifest", mf, "--cz", self.cz, "--waypoints", self.wp, "--dest", self.dst])
        self.assertEqual(code, cz.EXIT_MANIFEST)
        self.assertFalse(os.path.exists(os.path.join(self.t, "evil.bsp")))

    def test_idempotent(self):
        rows = self.unit("a") + self.unit("b")
        first = self.run_install(rows)
        second = self.run_install(rows)
        self.assertEqual((first.copied, second.copied), (4, 0))
        self.assertEqual(second.present, 4)

    def test_main_exit_codes(self):
        rows = self.unit("a")
        mf = os.path.join(self.t, "m.tsv")
        cz.write_manifest(rows, {"sypb_commit": "x"}, mf)
        args = ["install", "--manifest", mf, "--cz", self.cz, "--waypoints", self.wp, "--dest", self.dst]
        quiet = io.StringIO()
        with redirect_stdout(quiet), redirect_stderr(quiet):
            self.assertEqual(cz.main(args), 0)
            self.assertEqual(cz.main([]), cz.EXIT_USAGE)
            self.assertEqual(cz.main(["install"]), cz.EXIT_USAGE)
            self.assertEqual(cz.main(args[:4] + [os.path.join(self.t, "nope")] + args[5:]), cz.EXIT_ROOT)
            self.assertEqual(cz.main(args[:-1] + [os.path.join(self.t, "nodst")]), cz.EXIT_ROOT)
            os.remove(os.path.join(self.wp, "a.pwf"))
            os.remove(os.path.join(self.dst, "maps/a.bsp"))
            self.assertEqual(cz.main(args), cz.EXIT_MISSING)
            self.assertEqual(cz.main(["check", "--manifest", mf]), 0)
            bad = os.path.join(self.t, "bad.tsv")
            write(bad, b"junk line\n")
            self.assertEqual(cz.main(["check", "--manifest", bad]), cz.EXIT_MANIFEST)
            self.assertEqual(cz.main(["check", "--manifest", os.path.join(self.t, "none.tsv")]), cz.EXIT_MANIFEST)


class Fetch(InstallBase):
    def test_fetch_patched_pwf_checks_original_then_patched(self):
        orig = make_pwf("a")
        patched = orig + b"edited"
        rows = [cz.Row("a", "pwf", "maps/a.pwf", sha(patched))]
        old_p, old_l = cz.PATCHED_PWF, cz.load_patch
        cz.PATCHED_PWF = {"a.pwf": (sha(orig), "unused")}
        cz.load_patch = lambda script: (lambda body: body + b"edited")

        class Resp(io.BytesIO):
            def __enter__(self):
                return self

            def __exit__(self, *a):
                return False
        try:
            self.assertEqual(cz.fetch(rows, self.wp, "c", lambda url: Resp(orig), out=self.log.append), 0)
            with open(os.path.join(self.wp, "a.pwf"), "rb") as f:
                self.assertEqual(f.read(), patched)
            os.remove(os.path.join(self.wp, "a.pwf"))
            self.assertEqual(cz.fetch(rows, self.wp, "c", lambda url: Resp(b"not the original"), out=self.log.append), 1)
            self.assertFalse(os.path.exists(os.path.join(self.wp, "a.pwf")))
        finally:
            cz.PATCHED_PWF, cz.load_patch = old_p, old_l

    def test_fetch_uses_pinned_commit_and_checks_hash(self):
        good, bad = make_pwf("a"), make_pwf("b")
        rows = [cz.Row("a", "pwf", "maps/a.pwf", sha(good)), cz.Row("b", "pwf", "maps/b.pwf", sha(bad)), cz.Row("a", "file", "maps/a.bsp", "a" * 64)]
        urls = []

        class Resp(io.BytesIO):
            def __enter__(self):
                return self

            def __exit__(self, *a):
                return False

        def opener(url):
            urls.append(url)
            return Resp(good if url.endswith("a.pwf") else b"tampered")

        failures = cz.fetch(rows, self.wp, "6d152c98", opener, out=self.log.append)
        self.assertEqual(failures, 1)
        self.assertTrue(all("/6d152c98/Waypoints/" in u for u in urls))
        self.assertEqual(len(urls), 2)
        self.assertTrue(os.path.exists(os.path.join(self.wp, "a.pwf")))
        self.assertFalse(os.path.exists(os.path.join(self.wp, "b.pwf")))
        urls.clear()
        cz.fetch(rows[:1], self.wp, "6d152c98", opener, out=self.log.append)
        self.assertEqual(urls, [])                       # already there with the right hash: no download

    def test_fetch_network_error_counts(self):
        def opener(url):
            raise OSError("offline")
        self.assertEqual(cz.fetch([cz.Row("a", "pwf", "maps/a.pwf", "a" * 64)], self.wp, "c", opener, out=self.log.append), 1)


class Generate(InstallBase):
    def test_generate_small_world(self):
        hl, tf, quar = os.path.join(self.t, "hl"), os.path.join(self.t, "tf"), os.path.join(self.t, "quar")
        write(os.path.join(hl, "valve", "halflife.wad"), make_wad(["hl_tex"]))
        write(os.path.join(tf, "cs_dust.wad"), make_wad(["dust_tex"]))
        write(os.path.join(self.cz, "cz.wad"), make_wad(["cz_tex"]))
        write(os.path.join(quar, "valve", "sprites", "glow03.spr"), b"q")
        write(os.path.join(hl, "valve", "sound", "hl.wav"), b"h")
        self.src("models/prop.mdl", make_mdl(1, 0))
        self.src("models/propT.mdl", b"T")
        self.src("gfx/env/skyup.tga", b"s")
        ents = ('{ "classname" "worldspawn" "wad" "\\\\x\\\\halflife.wad;cs_dust.wad;cz.wad" "skyname" "sky" }\n'
                '{ "classname" "env_sprite" "model" "sprites/glow03.spr" }\n{ "classname" "x" "model" "models/prop.mdl" }\n'
                '{ "classname" "ambient_generic" "message" "hl.wav" }\n{ "classname" "ambient_generic" "message" "lost.wav" }')
        self.src("maps/de_x.bsp", make_bsp(ents, [("hl_tex", False), ("dust_tex", False), ("cz_tex", False), ("emb", True)]))
        self.pwf("de_x")
        self.src("maps/as_old.bsp", make_bsp("{ }"))
        imp = write(os.path.join(self.t, "imp.bat"), b'call :row "%CS%\\cs_dust.wad" "cs_dust.wad" ' + b"a" * 64 + b"\ncall :row \"s\" \"maps\\as_old.bsp\" " + b"b" * 64 + b"\n")
        out = os.path.join(self.t, "o.tsv")
        chosen = cz.generate(self.cz, os.path.join(self.t, "hl"), quar, imp, ["Waypoints/de_x.pwf", "Waypoints/as_old.pwf"], "commit", self.wp, tf, out,
                             out=self.log.append)
        self.assertEqual(chosen, ["de_x"])
        _h, rows = cz.read_manifest(out)
        got = {(r.kind, r.path) for r in rows}
        self.assertIn(("file", "maps/de_x.bsp"), got)
        self.assertIn(("pwf", "maps/de_x.pwf"), got)
        self.assertIn(("dep", "cs_dust.wad"), got)
        self.assertIn(("file", "cz.wad"), got)
        self.assertNotIn(("file", "halflife.wad"), got)
        self.assertIn(("file", "models/propT.mdl"), got)
        self.assertIn(("gap", "sprites/glow03.spr"), got)
        self.assertIn(("gap", "sound/lost.wav"), got)
        self.assertNotIn(("gap", "sound/hl.wav"), got)
        self.assertIn(("file", "gfx/env/skyup.tga"), got)
        self.assertIn(("gap", "gfx/env/skydn.tga"), got)

    def test_unresolved_texture_refused(self):
        write(os.path.join(self.t, "hl", "valve", "halflife.wad"), make_wad(["a"]))
        self.src("maps/de_x.bsp", make_bsp('{ "classname" "worldspawn" "wad" "halflife.wad" }', [("nowhere", False)]))
        self.pwf("de_x")
        imp = write(os.path.join(self.t, "imp.bat"), b"")
        with self.assertRaises(ValueError):
            cz.generate(self.cz, os.path.join(self.t, "hl"), "", imp, ["Waypoints/de_x.pwf"], "c", self.wp, "", os.path.join(self.t, "o.tsv"), out=self.log.append)


class CommittedManifest(unittest.TestCase):
    def test_committed_manifest_is_valid(self):
        header, rows = cz.read_manifest(REAL_MANIFEST)
        self.assertEqual(header["sypb_commit"], "6d152c987f7abb19c56e9c3488c3c81e10a80b41")
        maps = sorted({r.map for r in rows})
        self.assertEqual(len(maps), 41)
        self.assertNotIn("as_oilrig", maps)
        self.assertNotIn("de_dust2_cz", maps)
        for m in maps:
            mine = [r for r in rows if r.map == m]
            self.assertEqual([r.path for r in mine if r.kind == "file" and r.path.endswith(".bsp")], ["maps/%s.bsp" % m])
            self.assertEqual([r.path for r in mine if r.kind == "pwf"], ["maps/%s.pwf" % m])
        self.assertTrue(all(cz.safe_dest(r.path) for r in rows))


if __name__ == "__main__":
    unittest.main()
