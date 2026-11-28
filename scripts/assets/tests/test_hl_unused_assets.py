"""Tests for hl_unused_assets.py. Every test builds a throw-away fake install under a temp directory; none touches D:\\Games."""
import hashlib
import os
import struct
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import hl_unused_assets as hua  # noqa: E402


def write(path, data=b"x"):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    mode = "wb" if isinstance(data, bytes) else "w"
    with open(path, mode) as f:
        f.write(data)
    return path


def make_model(events=(), numseq=1):
    """A minimal IDST v10 model with one sequence that holds the given (event, option) pairs."""
    header_size = 244
    seq_off = header_size
    ev_off = seq_off + 176 * numseq
    hdr = bytearray(header_size)
    hdr[0:4] = b"IDST"
    struct.pack_into("<i", hdr, 4, 10)
    struct.pack_into("<ii", hdr, 160, numseq, seq_off)
    seq = bytearray(176 * numseq)
    if numseq:
        struct.pack_into("<ii", seq, 48, len(events), ev_off)
    evs = b""
    for event, option in events:
        evs += struct.pack("<iii", 0, event, 0) + option.encode("latin-1").ljust(64, b"\0")
    return bytes(hdr) + bytes(seq) + evs


def make_bsp(entities, truncate=0):
    blob = entities.encode("latin-1") + b"\0"
    header = struct.pack("<iii", 30, 4 + 8 * 15, len(blob)) + b"\0" * (8 * 14)
    data = header + blob
    return data[:len(data) - truncate] if truncate else data


class Fake:
    """A fake install: <root>/hl/valve, <root>/tf, <root>/fork, <root>/import.bat, <root>/rules.txt"""

    def __init__(self, tmp):
        self.root = tmp
        self.hl = os.path.join(tmp, "hl")
        self.valve = os.path.join(self.hl, "valve")
        self.tf = os.path.join(tmp, "tf")
        self.fork = os.path.join(tmp, "fork")
        self.imp = os.path.join(tmp, "import.bat")
        self.rules = os.path.join(tmp, "rules.txt")
        os.makedirs(self.valve)
        os.makedirs(self.tf)
        os.makedirs(os.path.join(self.fork, "server"))
        write(self.imp, "@echo off\n")
        write(self.rules, "models/v_*.mdl\nmodels/w_*.mdl\nsound/weapons/*.wav\nsprites/weapon_*.txt\nkeep sprites/weapon_question.txt\n")

    def v(self, rel, data=b"x"):
        return write(os.path.join(self.valve, rel), data)


class LoadScope(unittest.TestCase):
    def test_globs_and_keeps(self):
        with tempfile.TemporaryDirectory() as t:
            p = write(os.path.join(t, "r.txt"), "# c\n\nmodels/v_*.mdl   # trailing\nkeep Models/W_Box.mdl\n")
            s = hua.load_scope(p)
            self.assertEqual(s.patterns, ["models/v_*.mdl"])
            self.assertEqual(s.keeps, ["models/w_box.mdl"])

    def test_unknown_directive(self):
        with tempfile.TemporaryDirectory() as t:
            p = write(os.path.join(t, "r.txt"), "drop models/x.mdl\n")
            with self.assertRaises(ValueError):
                hua.load_scope(p)


class Candidates(unittest.TestCase):
    def test_only_matching_files_case_insensitive(self):
        with tempfile.TemporaryDirectory() as t:
            f = Fake(t)
            f.v("models/V_357.MDL")
            f.v("models/scientist.mdl")
            f.v("sound/weapons/a.wav")
            f.v("sound/ambience/b.wav")
            f.v("sprites/weapon_x.txt")
            got = hua.candidates(f.hl, hua.load_scope(f.rules))
            self.assertEqual(got, {"models/v_357.mdl", "sound/weapons/a.wav", "sprites/weapon_x.txt"})


class CodeRefs(unittest.TestCase):
    def test_literal_pattern_and_ignored_wildcards(self):
        with tempfile.TemporaryDirectory() as t:
            f = Fake(t)
            write(os.path.join(f.fork, "server", "a.cpp"),
                  'PRECACHE_MODEL("models/v_tripmine.mdl"); EMIT("weapons/ric%d.wav"); LOAD("sprites/%s.spr"); M("%s/%s%i%i.mdl");\n')
            r = hua.code_refs(f.fork)
            self.assertIsNotNone(r.match("models/v_tripmine.mdl"))
            self.assertIsNotNone(r.match("sound/weapons/ric3.wav"))
            self.assertIsNotNone(r.match("weapons/ric12.wav"))
            self.assertIsNone(r.match("sound/weapons/ricX.wav"))
            # regression of the prototype's false positive: bare %s wildcards must not keep everything
            self.assertIsNone(r.match("sprites/anything.spr"))
            self.assertIsNone(r.match("models/anything/a11.mdl"))


class BspRefs(unittest.TestCase):
    def test_values_and_prefixes(self):
        with tempfile.TemporaryDirectory() as t:
            p = write(os.path.join(t, "a.bsp"), make_bsp(
                '{\n"classname" "worldspawn"\n"model" "models/w_x.mdl"\n"message" "!ambience/a.wav"\n"noise" "*weapons/n.wav"\n"spr" "sprites/s.spr"\n"x" "plain"\n}\n'))
            r = hua.bsp_refs([p])
            self.assertIsNotNone(r.match("models/w_x.mdl"))
            self.assertIsNotNone(r.match("sound/ambience/a.wav"))
            self.assertIsNotNone(r.match("sound/weapons/n.wav"))
            self.assertIsNotNone(r.match("sprites/s.spr"))
            self.assertIsNone(r.match("plain"))

    def test_truncated_lump(self):
        with tempfile.TemporaryDirectory() as t:
            p = write(os.path.join(t, "a.bsp"), make_bsp('{\n"model" "models/a.mdl"\n}\n', truncate=10))
            with self.assertRaises(ValueError):
                hua.bsp_refs([p])


class SpriteLists(unittest.TestCase):
    def test_third_column(self):
        with tempfile.TemporaryDirectory() as t:
            p = write(os.path.join(t, "hud.txt"), "2\n// comment\n\ncrosshair 320 crosshairs 0 48 24 24\nweapon 640 weapons/x/sel 0 90 170 45\n")
            r = hua.sprite_list_refs([p])
            self.assertIsNotNone(r.match("sprites/crosshairs.spr"))
            self.assertIsNotNone(r.match("sprites/weapons/x/sel.spr"))
            self.assertIsNone(r.match("sprites/2.spr"))


class Sentences(unittest.TestCase):
    def test_default_and_explicit_folder_and_modifiers(self):
        with tempfile.TemporaryDirectory() as t:
            p = write(os.path.join(t, "sentences.txt"), "// c\nHG_ALERT0 hgrunt/alert(p110) fvox/bell, ding(e10)\n")
            r = hua.sentence_refs(p)
            self.assertIsNotNone(r.match("sound/hgrunt/alert.wav"))
            self.assertIsNotNone(r.match("sound/fvox/bell.wav"))
            self.assertIsNotNone(r.match("sound/vox/ding.wav"))
            self.assertIsNone(r.match("sound/vox/alert.wav"))

    def test_missing_file(self):
        self.assertEqual(hua.sentence_refs("does-not-exist.txt").exact, {})


class ModelEvents(unittest.TestCase):
    def test_5004_collected_other_ignored_nonidst_ignored(self):
        with tempfile.TemporaryDirectory() as t:
            m = write(os.path.join(t, "a.mdl"), make_model([(5004, "weapons/a.wav"), (5001, "33"), (5004, "")]))
            junk = write(os.path.join(t, "b.mdl"), b"NOTAMODEL" * 50)
            self.assertEqual(hua.model_events(m), ["weapons/a.wav"])
            self.assertEqual(hua.model_events(junk), [])
            r = hua.model_event_refs([m, junk])
            self.assertIsNotNone(r.match("sound/weapons/a.wav"))


class ImportSources(unittest.TestCase):
    def test_hl_rows_found_cs_ignored(self):
        with tempfile.TemporaryDirectory() as t:
            p = write(os.path.join(t, "i.bat"),
                      'call :row "%HLV%\\models\\w_357ammobox.mdl" "x" aa\n'
                      'call :row "%AMMO%\\w_9mmclip.mdl" "x" aa\n'
                      'call :row "%HL_ROOT%\\valve\\sprites\\640hud7.spr" "x" aa\n'
                      'call :row "%CS%\\sound\\weapons\\usp.wav" "x" aa\n'
                      'call :row "%C%\\models\\v_deagle.mdl" "x" aa\n')
            r = hua.import_sources(p)
            self.assertIsNotNone(r.match("models/w_357ammobox.mdl"))
            self.assertIsNotNone(r.match("models/w_9mmclip.mdl"))
            self.assertIsNotNone(r.match("sprites/640hud7.spr"))
            self.assertIsNone(r.match("sound/weapons/usp.wav"))
            self.assertIsNone(r.match("models/v_deagle.mdl"))


class Classify(unittest.TestCase):
    def build(self, t):
        f = Fake(t)
        f.v("models/v_357.mdl", make_model())
        f.v("models/w_x.mdl", make_model())
        f.v("models/w_xt.mdl")
        f.v("models/w_y.mdl", make_model())
        f.v("models/w_yt.mdl")
        f.v("models/scientist.mdl", make_model([(5004, "weapons/kept_by_event.wav")]))
        f.v("models/w_dead.mdl", make_model([(5004, "weapons/only_dead.wav")]))
        f.v("sound/weapons/kept_by_event.wav")
        f.v("sound/weapons/only_dead.wav")
        f.v("sound/weapons/unused.wav")
        f.v("sprites/weapon_question.txt")
        f.v("sprites/weapon_old.txt")
        write(os.path.join(f.fork, "server", "a.cpp"), 'x("models/w_x.mdl");\n')
        return f

    def test_remove_keep_reasons_companions_events_and_keep_lines(self):
        with tempfile.TemporaryDirectory() as t:
            f = self.build(t)
            res = hua.build_list(f.hl, f.tf, f.fork, f.imp, f.rules)
            keep = dict(res.keep)
            self.assertIn("models/w_x.mdl", keep)
            self.assertIn("code reference", keep["models/w_x.mdl"])
            self.assertIn("models/w_xt.mdl", keep)           # companion of a kept model
            self.assertIn("companion", keep["models/w_xt.mdl"])
            self.assertIn("sound/weapons/kept_by_event.wav", keep)   # played by a model that stays
            self.assertIn("sprites/weapon_question.txt", keep)       # keep line wins
            self.assertEqual(res.remove, sorted(["models/v_357.mdl", "models/w_y.mdl", "models/w_yt.mdl", "models/w_dead.mdl",
                                                 "sound/weapons/only_dead.wav", "sound/weapons/unused.wav", "sprites/weapon_old.txt"]))

    def test_listing_is_read_only(self):
        with tempfile.TemporaryDirectory() as t:
            f = self.build(t)
            before = snapshot(f.hl)
            hua.render_list(hua.build_list(f.hl, f.tf, f.fork, f.imp, f.rules), f.hl)
            self.assertEqual(before, snapshot(f.hl))


def snapshot(root):
    out = {}
    for dp, _d, files in os.walk(root):
        for n in files:
            p = os.path.join(dp, n)
            with open(p, "rb") as fh:
                out[os.path.relpath(p, root)] = (hashlib.sha256(fh.read()).hexdigest(), os.path.getmtime(p))
    return out


class ConfirmToken(unittest.TestCase):
    def test_same_input_same_token_one_more_file_changes_it(self):
        with tempfile.TemporaryDirectory() as t:
            f = Classify().build(t)
            r1 = hua.build_list(f.hl, f.tf, f.fork, f.imp, f.rules)
            r2 = hua.build_list(f.hl, f.tf, f.fork, f.imp, f.rules)
            t1 = hua.confirm_token(hua.render_list(r1, f.hl))
            self.assertEqual(t1, hua.confirm_token(hua.render_list(r2, f.hl)))
            f.v("sound/weapons/another.wav")
            r3 = hua.build_list(f.hl, f.tf, f.fork, f.imp, f.rules)
            self.assertNotEqual(t1, hua.confirm_token(hua.render_list(r3, f.hl)))


class ApplyRestore(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.f = Classify().build(self.tmp.name)
        self.q = os.path.join(self.tmp.name, "quarantine")
        self.manifest = os.path.join(self.q, "m.txt")
        self.res = hua.build_list(self.f.hl, self.f.tf, self.f.fork, self.f.imp, self.f.rules)

    def tearDown(self):
        self.tmp.cleanup()

    def test_move_manifest_and_byte_identical_restore(self):
        before = snapshot(self.f.valve)
        n = hua.apply_moves(self.res.remove, self.f.hl, self.q, self.manifest)
        self.assertEqual(n, len(self.res.remove))
        for rel in self.res.remove:
            self.assertFalse(os.path.exists(os.path.join(self.f.valve, rel)))
            self.assertTrue(os.path.exists(os.path.join(self.q, "valve", rel)))
        _hl, _q, entries = hua.read_manifest(self.manifest)
        self.assertEqual([e[0] for e in entries], self.res.remove)
        self.assertEqual(len(entries[0][2]), 64)
        # a second listing has nothing to move
        again = hua.build_list(self.f.hl, self.f.tf, self.f.fork, self.f.imp, self.f.rules)
        self.assertEqual(again.remove, [])
        self.assertEqual(hua.restore_files(self.manifest), n)
        after = snapshot(self.f.valve)
        self.assertEqual({k: v[0] for k, v in before.items()}, {k: v[0] for k, v in after.items()})

    def test_restore_refuses_to_overwrite_a_different_file(self):
        hua.apply_moves(self.res.remove, self.f.hl, self.q, self.manifest)
        target = os.path.join(self.f.valve, self.res.remove[0])
        write(target, b"someone else's file")
        with self.assertRaises(FileExistsError):
            hua.restore_files(self.manifest)
        # nothing was restored and the other file is untouched
        with open(target, "rb") as fh:
            self.assertEqual(fh.read(), b"someone else's file")
        self.assertTrue(os.path.exists(os.path.join(self.q, "valve", self.res.remove[0])))

    def test_apply_refuses_a_quarantine_inside_the_install(self):
        with self.assertRaises(ValueError):
            hua.apply_moves(self.res.remove, self.f.hl, os.path.join(self.f.hl, "q"), os.path.join(self.tmp.name, "m.txt"))
        self.assertTrue(os.path.exists(os.path.join(self.f.valve, self.res.remove[0])))

    def test_failure_part_way_keeps_a_manifest_that_restore_can_use(self):
        os.makedirs(os.path.join(self.q, "valve", os.path.dirname(self.res.remove[-1])), exist_ok=True)
        write(os.path.join(self.q, "valve", self.res.remove[-1]), b"in the way")
        with self.assertRaises(FileExistsError):
            hua.apply_moves(self.res.remove, self.f.hl, self.q, self.manifest)
        _hl, _q, entries = hua.read_manifest(self.manifest)
        self.assertEqual(len(entries), len(self.res.remove) - 1)
        os.remove(os.path.join(self.q, "valve", self.res.remove[-1]))
        self.assertEqual(hua.restore_files(self.manifest), len(entries))


class Cli(unittest.TestCase):
    def args(self, f, *extra):
        return ["--hl-root", f.hl, "--tf-dir", f.tf, "--fork", f.fork, "--import-script", f.imp, "--rules", f.rules] + list(extra)

    def test_apply_needs_the_current_token(self):
        with tempfile.TemporaryDirectory() as t:
            f = Classify().build(t)
            q = os.path.join(t, "q")
            self.assertEqual(hua.main(self.args(f, "--apply", "--quarantine", q)), hua.EXIT_CONFIRM)
            self.assertEqual(hua.main(self.args(f, "--apply", "--quarantine", q, "--confirm", "wrong")), hua.EXIT_CONFIRM)
            self.assertTrue(os.path.exists(os.path.join(f.valve, "models", "v_357.mdl")))
            res = hua.build_list(f.hl, f.tf, f.fork, f.imp, f.rules)
            token = hua.confirm_token(hua.render_list(res, f.hl))
            man = os.path.join(t, "man.txt")
            self.assertEqual(hua.main(self.args(f, "--apply", "--quarantine", q, "--confirm", token, "--manifest", man)), 0)
            self.assertFalse(os.path.exists(os.path.join(f.valve, "models", "v_357.mdl")))
            self.assertEqual(hua.main(["--restore", man]), 0)
            self.assertTrue(os.path.exists(os.path.join(f.valve, "models", "v_357.mdl")))

    def test_usage_error_without_required_options(self):
        self.assertEqual(hua.main(["--list"]), hua.EXIT_USAGE)


if __name__ == "__main__":
    unittest.main()
