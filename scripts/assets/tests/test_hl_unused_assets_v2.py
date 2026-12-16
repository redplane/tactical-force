"""P11l tests for hl_unused_assets.py: groups, dead code, sentences, group restore. Throw-away folders only, never D:\\Games."""
import io
import os
import sys
import tempfile
import unittest
from contextlib import redirect_stderr, redirect_stdout

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hl_unused_assets as hua  # noqa: E402
from test_hl_unused_assets import Fake, make_bsp, make_model, snapshot, write  # noqa: E402

SCOPE_V2 = """\
protect models/player.mdl
protect models/player/*
protect sprites/hud.txt
keep sprites/weapon_question.txt
group weapons
models/v_*.mdl
sprites/weapon_*.txt
group npcs
dead-code server/monsters/*
live-code server/monsters/generic.*
dead-literal models/holo.mdl
models/zombie*.mdl
sound/zombie/*.wav
group voice
dead-literal C1A0_
sound/vox/*.wav
group world
models/*.mdl
sound/ambience/*.wav
"""

FILTER_HEADER = "#define TF_FILTERED_HL_CLASSNAMES( X ) \\\n X( monster_zombie, HLNpc ) \\\n X( speaker, HLVoice )\n"


def fake_v2(tmp, scope=SCOPE_V2):
    f = Fake(tmp)
    write(f.rules, scope)
    return f


class ScopeV2(unittest.TestCase):
    def test_directives_parsed(self):
        with tempfile.TemporaryDirectory() as t:
            s = hua.load_scope(write(os.path.join(t, "r.txt"), SCOPE_V2))
            self.assertEqual(s.protects, ["models/player.mdl", "models/player/*", "sprites/hud.txt"])
            self.assertEqual(s.keeps, ["sprites/weapon_question.txt"])
            self.assertEqual(s.order, ["weapons", "npcs", "voice", "world"])
            n = s.groups["npcs"]
            self.assertEqual(n.dead, ["server/monsters/*"])
            self.assertEqual(n.live, ["server/monsters/generic.*"])
            self.assertEqual(n.literals, ["models/holo.mdl"])
            self.assertEqual(n.patterns, ["models/zombie*.mdl", "sound/zombie/*.wav"])

    def test_v1_file_loads_into_group_default(self):
        with tempfile.TemporaryDirectory() as t:
            s = hua.load_scope(write(os.path.join(t, "r.txt"), "models/v_*.mdl\nkeep models/w_box.mdl\n"))
            self.assertEqual(s.order, ["default"])
            self.assertEqual(s.groups["default"].patterns, ["models/v_*.mdl"])

    def test_errors(self):
        with tempfile.TemporaryDirectory() as t:
            for text in ("dead-code server/*\n", "group a\ngroup a\n", "group a\nfrobnicate x y\n", "dead-literal x\n"):
                with self.assertRaises(ValueError, msg=text):
                    hua.load_scope(write(os.path.join(t, "r.txt"), text))


class PatternGroup(unittest.TestCase):
    def test_first_group_wins_and_protected_is_none(self):
        with tempfile.TemporaryDirectory() as t:
            s = hua.load_scope(write(os.path.join(t, "r.txt"), SCOPE_V2))
            self.assertEqual(hua.pattern_group(s, "models/v_357.mdl"), "weapons")
            self.assertEqual(hua.pattern_group(s, "models/zombie.mdl"), "npcs")
            self.assertEqual(hua.pattern_group(s, "models/other.mdl"), "world")
            self.assertIsNone(hua.pattern_group(s, "models/player.mdl"))
            self.assertIsNone(hua.pattern_group(s, "models/player/vip/vip.mdl"))
            self.assertIsNone(hua.pattern_group(s, "sound/common/x.wav"))


class CodeRefsDead(unittest.TestCase):
    def tree(self, t):
        f = Fake(t)
        write(os.path.join(f.fork, "server", "monsters", "dead.cpp"), 'x("models/in_dead_cpp.mdl");\n')
        write(os.path.join(f.fork, "server", "monsters", "dead.h"), 'x("models/in_dead_h.mdl");\n')
        write(os.path.join(f.fork, "server", "monsters", "generic.cpp"), 'x("models/in_live_exception.mdl");\n')
        write(os.path.join(f.fork, "server", "live.cpp"), 'x("models/in_live.mdl"); x("models/holo.mdl");\n')
        write(os.path.join(f.fork, "common", "c.cpp"), 'x("models/in_common.mdl");\n')
        return f

    def test_dead_files_literals_and_common(self):
        with tempfile.TemporaryDirectory() as t:
            f = self.tree(t)
            r = hua.code_refs(f.fork, dead=["server/monsters/*"], live=["server/monsters/generic.*"], dead_literals=["models/holo.mdl"])
            self.assertIsNone(r.match("models/in_dead_cpp.mdl"))
            self.assertIsNone(r.match("models/in_dead_h.mdl"))
            self.assertIsNotNone(r.match("models/in_live_exception.mdl"))
            self.assertIsNotNone(r.match("models/in_live.mdl"))
            self.assertIsNone(r.match("models/holo.mdl"))      # a dead literal in a live file is ignored
            self.assertIsNotNone(r.match("models/in_common.mdl"))

    def test_defaults_keep_everything(self):
        with tempfile.TemporaryDirectory() as t:
            f = self.tree(t)
            r = hua.code_refs(f.fork)
            for m in ("in_dead_cpp", "in_dead_h", "in_live_exception", "in_live", "holo", "in_common"):
                self.assertIsNotNone(r.match("models/%s.mdl" % m), m)


class SentenceTable(unittest.TestCase):
    def test_folder_carries_and_endings_stripped(self):
        with tempfile.TemporaryDirectory() as t:
            p = write(os.path.join(t, "s.txt"), "// c\nA1 hgrunt/clik grenade! (p110) up, vox/down.\nB2 plain\n")
            tab = hua.sentence_table(p)
            self.assertEqual(tab["A1"], ["sound/hgrunt/clik.wav", "sound/hgrunt/grenade.wav", "sound/hgrunt/up.wav", "sound/vox/down.wav"])
            self.assertEqual(tab["B2"], ["sound/vox/plain.wav"])


class ReferencedSentences(unittest.TestCase):
    def table(self):
        return {"NA0": ["sound/vox/a.wav"], "NA1": ["sound/vox/b.wav"], "ZED": ["sound/vox/z.wav"], "C": ["sound/vox/c.wav"], "C1": ["sound/vox/c1.wav"]}

    def test_exact_group_bang_and_short(self):
        t = self.table()
        self.assertEqual(hua.referenced_sentences(t, ["ZED"]), {"ZED"})
        self.assertEqual(hua.referenced_sentences(t, ["NA"]), {"NA0", "NA1"})      # group via trailing digits
        self.assertEqual(hua.referenced_sentences(t, ["!zed"]), {"ZED"})
        self.assertEqual(hua.referenced_sentences(t, ["C"]), set())                # one character never matches
        self.assertEqual(hua.referenced_sentences(t, ["plain text"]), set())

    def test_sources_bsp_event_and_dead_literal(self):
        with tempfile.TemporaryDirectory() as t:
            f = fake_v2(t)
            f.v("sound/vox/a.wav"), f.v("sound/vox/b.wav"), f.v("sound/vox/z.wav"), f.v("sound/vox/q.wav"), f.v("sound/vox/c.wav")
            f.v("sound/sentences.txt", "NA0 a\nNA1 b\nZED z\nQQ q\nC1A0_1 c\n")
            f.v("maps/m.bsp", make_bsp('{\n"classname" "x"\n"message" "!ZED"\n}\n'))
            write(os.path.join(f.fork, "server", "live.cpp"), 'x("NA");\n')
            write(os.path.join(f.fork, "server", "monsters", "dead.cpp"), 'x("C1A0_");\n')
            res = hua.build_list(f.hl, f.tf, f.fork, f.imp, f.rules)
            keep = dict(res.keep)
            self.assertIn("sound/vox/a.wav", keep)    # code literal NA selects NA0 and NA1
            self.assertIn("sound/vox/b.wav", keep)
            self.assertIn("sound/vox/z.wav", keep)    # a map value !ZED
            self.assertNotIn("sound/vox/q.wav", keep)
            self.assertNotIn("sound/vox/c.wav", keep)  # only the dead announcer literal names it... it is the voice group's own literal
            self.assertIn("sound/vox/q.wav", res.remove)


class TfTextRefs(unittest.TestCase):
    def test_materials_particles_and_bin(self):
        with tempfile.TemporaryDirectory() as t:
            write(os.path.join(t, "scripts", "materials.def"), "step weapons/x_step.wav, other/y.wav\n")
            write(os.path.join(t, "particles", "p.txt"), "sprite sprites/glow9.spr\n")
            write(os.path.join(t, "bin", "skip.txt"), "models/skipped.mdl\n")
            r = hua.tf_text_refs(t)
            self.assertIsNotNone(r.match("sound/weapons/x_step.wav"))
            self.assertIsNotNone(r.match("sound/other/y.wav"))
            self.assertIsNotNone(r.match("sprites/glow9.spr"))
            self.assertIsNone(r.match("models/skipped.mdl"))


class EngineSprites(unittest.TestCase):
    def test_eight_sprites(self):
        r = hua.engine_refs()
        for n in ("muzzleflash1", "muzzleflash2", "muzzleflash3", "richo1", "shellchrome", "dot", "laserbeam", "animglow01"):
            self.assertIsNotNone(r.match("sprites/%s.spr" % n), n)


class CompanionOfProtected(unittest.TestCase):
    def test_companions(self):
        with tempfile.TemporaryDirectory() as t:
            f = fake_v2(t)
            f.v("models/player.mdl", make_model()), f.v("models/playert.mdl")
            f.v("models/w_y.mdl", make_model()), f.v("models/w_yt.mdl")
            res = hua.build_list(f.hl, f.tf, f.fork, f.imp, f.rules)
            self.assertIn("models/playert.mdl", dict(res.keep))      # base protected, so it stays
            self.assertIn("models/w_y.mdl", res.remove)
            self.assertIn("models/w_yt.mdl", res.remove)


class GroupAttribution(unittest.TestCase):
    def test_groups(self):
        with tempfile.TemporaryDirectory() as t:
            f = fake_v2(t)
            f.v("sound/zombie/a.wav"), f.v("sound/zombie/b.wav"), f.v("sound/zombie/c.wav")
            f.v("models/holo.mdl", make_model())
            f.v("sound/ambience/amb.wav")
            write(os.path.join(f.fork, "server", "monsters", "dead.cpp"), 'x("zombie/a.wav"); x("models/holo.mdl");\n')
            write(os.path.join(f.fork, "server", "monsters", "dead2.cpp"), 'x("zombie/b.wav");\n')
            res = hua.build_list(f.hl, f.tf, f.fork, f.imp, f.rules)
            g = res.groups
            self.assertEqual(g["sound/zombie/a.wav"], ["npcs"])                    # pattern group npcs, needed by npcs: no repeat
            self.assertEqual(g["sound/zombie/c.wav"], ["npcs"])
            self.assertEqual(g["models/holo.mdl"], ["world", "npcs"])              # a world file that only npcs' dead code uses
            self.assertEqual(g["sound/ambience/amb.wav"], ["world"])               # unreferenced: pattern group only


class KeptGroups(unittest.TestCase):
    def test_kept_group(self):
        with tempfile.TemporaryDirectory() as t:
            f = fake_v2(t)
            f.v("sound/zombie/a.wav"), f.v("models/holo.mdl", make_model())
            write(os.path.join(f.fork, "server", "monsters", "dead.cpp"), 'x("models/holo.mdl");\n')
            r1 = hua.build_list(f.hl, f.tf, f.fork, f.imp, f.rules)
            r2 = hua.build_list(f.hl, f.tf, f.fork, f.imp, f.rules, kept_groups=["npcs"])
            self.assertIn("sound/zombie/a.wav", r1.remove)
            self.assertNotIn("sound/zombie/a.wav", r2.remove)
            self.assertIn(("sound/zombie/a.wav", "group kept: npcs"), r2.keep)
            self.assertIn("models/holo.mdl", dict(r2.keep))       # a kept group's dead code counts as live
            self.assertNotEqual(hua.confirm_token(hua.render_list(r1, f.hl)), hua.confirm_token(hua.render_list(r2, f.hl)))
            self.assertIn("kept groups: npcs", hua.render_list(r2, f.hl))


class DeadCodeConsistency(unittest.TestCase):
    def test_check(self):
        with tempfile.TemporaryDirectory() as t:
            f = fake_v2(t)
            hdr = write(os.path.join(t, "tf_map_filter.h"), FILTER_HEADER)
            write(os.path.join(f.fork, "server", "monsters", "zombie.cpp"), "LINK_ENTITY_TO_CLASS( monster_zombie, CZombie );\n")
            scope = hua.load_scope(f.rules)
            self.assertEqual(hua.check_dead_code(f.fork, scope, hdr), [])
            write(os.path.join(f.fork, "server", "monsters", "rogue.cpp"), "LINK_ENTITY_TO_CLASS( monster_rogue, CRogue );\n")
            problems = hua.check_dead_code(f.fork, scope, hdr)
            self.assertEqual(len(problems), 1)
            self.assertIn("monster_rogue", problems[0])
            self.assertEqual(hua.check_dead_code(f.fork, scope, hdr, kept_groups=["npcs"]), [])   # a kept group is not checked
            write(os.path.join(f.fork, "server", "monsters", "generic.cpp"), "LINK_ENTITY_TO_CLASS( monster_generic, CGen );\n")
            self.assertEqual(len(hua.check_dead_code(f.fork, scope, hdr)), 1)                      # live-code exception is not checked
            args = ["--hl-root", f.hl, "--tf-dir", f.tf, "--fork", f.fork, "--import-script", f.imp, "--rules", f.rules, "--filter-header", hdr, "--list"]
            with redirect_stderr(io.StringIO()):
                self.assertEqual(hua.main(args), hua.EXIT_SCOPE)


class ManifestGroups(unittest.TestCase):
    def test_fourth_column_and_fallback(self):
        with tempfile.TemporaryDirectory() as t:
            f = fake_v2(t)
            f.v("models/v_a.mdl"), f.v("sound/zombie/a.wav")
            q = os.path.join(t, "q")
            man = os.path.join(q, "manifest-1.txt")
            hua.apply_moves(["models/v_a.mdl", "sound/zombie/a.wav"], f.hl, q, man, {"sound/zombie/a.wav": ["npcs", "voice"]})
            _hl, _q, entries = hua.read_manifest(man)
            self.assertTrue(all(len(e) == 3 for e in entries))
            scope = hua.load_scope(f.rules)
            g = hua.read_manifest_groups(man, scope)
            self.assertEqual(g["sound/zombie/a.wav"], ["npcs", "voice"])
            self.assertEqual(g["models/v_a.mdl"], ["weapons"])       # no 4th column: the pattern group of the scope


class RestoreGroup(unittest.TestCase):
    def setup(self, t):
        f = fake_v2(t)
        f.v("sound/zombie/a.wav", b"zombie-a"), f.v("sound/zombie/b.wav", b"zombie-b"), f.v("models/v_a.mdl", b"vmodel")
        q = os.path.join(t, "q")
        man = os.path.join(q, "manifest-1.txt")
        hua.apply_moves(["models/v_a.mdl", "sound/zombie/a.wav", "sound/zombie/b.wav"], f.hl, q, man,
                        {"sound/zombie/a.wav": ["npcs"], "sound/zombie/b.wav": ["npcs", "voice"], "models/v_a.mdl": ["weapons"]})
        return f, q, man, hua.load_scope(f.rules)

    def test_only_that_group_returns_manifest_rewritten_and_kept(self):
        with tempfile.TemporaryDirectory() as t:
            f, q, man, scope = self.setup(t)
            n = hua.restore_group("npcs", q, scope)
            self.assertEqual(n, 2)
            with open(os.path.join(f.valve, "sound/zombie/a.wav"), "rb") as fh:
                self.assertEqual(fh.read(), b"zombie-a")
            self.assertFalse(os.path.exists(os.path.join(f.valve, "models/v_a.mdl")))
            _hl, _q, entries = hua.read_manifest(man)
            self.assertEqual([e[0] for e in entries], ["models/v_a.mdl"])
            self.assertEqual(hua.read_kept_groups(hua.kept_groups_path(q)), ["npcs"])
            self.assertEqual(hua.restore_files(man), 1)                  # a full restore of the rest still works
            self.assertTrue(os.path.exists(os.path.join(f.valve, "models/v_a.mdl")))

    def test_two_manifests_listing_one_file_move_it_once(self):
        with tempfile.TemporaryDirectory() as t:
            f, q, man, scope = self.setup(t)
            import shutil
            shutil.copy(man, os.path.join(q, "manifest-0.txt"))
            self.assertEqual(hua.restore_group("npcs", q, scope), 2)

    def test_refuses_a_different_file_and_a_bad_checksum_and_unknown_group(self):
        with tempfile.TemporaryDirectory() as t:
            f, q, man, scope = self.setup(t)
            write(os.path.join(f.valve, "sound/zombie/b.wav"), b"someone else's")
            with self.assertRaises(FileExistsError):
                hua.restore_group("npcs", q, scope)
            self.assertFalse(os.path.exists(os.path.join(f.valve, "sound/zombie/a.wav")))   # nothing moved
            os.remove(os.path.join(f.valve, "sound/zombie/b.wav"))
            write(os.path.join(q, "valve", "sound/zombie/a.wav"), b"tampered")
            with self.assertRaises(ValueError):
                hua.restore_group("npcs", q, scope)
            with self.assertRaises(ValueError):
                hua.restore_group("nonsense", q, scope)


class UnkeepGroup(unittest.TestCase):
    def test_unkeep(self):
        with tempfile.TemporaryDirectory() as t:
            self.assertEqual(hua.read_kept_groups(hua.kept_groups_path(t)), [])          # a missing file is fine
            hua.write_kept_groups(hua.kept_groups_path(t), ["npcs", "items"])
            hua.unkeep_group("npcs", t)
            self.assertEqual(hua.read_kept_groups(hua.kept_groups_path(t)), ["items"])
            with self.assertRaises(ValueError):
                hua.unkeep_group("npcs", t)


class CliV2(unittest.TestCase):
    def run_cli(self, argv):
        out, err = io.StringIO(), io.StringIO()
        with redirect_stdout(out), redirect_stderr(err):
            code = hua.main(argv)
        return code, out.getvalue(), err.getvalue()

    def test_restore_group_hint_and_unknown_group(self):
        with tempfile.TemporaryDirectory() as t:
            f, q, man, scope = RestoreGroup().setup(t)
            code, out, _ = self.run_cli(["--rules", f.rules, "--quarantine", q, "--restore-group", "npcs"])
            self.assertEqual(code, 0)
            self.assertIn("+tf_hl_allow npcs", out)
            code, out, _ = self.run_cli(["--rules", f.rules, "--quarantine", q, "--restore-group", "weapons"])
            self.assertEqual(code, 0)
            self.assertNotIn("tf_hl_allow", out)
            code, _, err = self.run_cli(["--rules", f.rules, "--quarantine", q, "--restore-group", "nonsense"])
            self.assertEqual(code, hua.EXIT_USAGE)
            code, _, _ = self.run_cli(["--rules", f.rules, "--quarantine", q, "--unkeep-group", "nonsense"])
            self.assertEqual(code, hua.EXIT_USAGE)
            code, out, _ = self.run_cli(["--rules", f.rules, "--quarantine", q, "--unkeep-group", "npcs"])
            self.assertEqual(code, 0)

    def test_list_has_the_group_summary_and_is_read_only(self):
        with tempfile.TemporaryDirectory() as t:
            f = fake_v2(t)
            f.v("sound/zombie/a.wav"), f.v("sound/ambience/x.wav")
            before = snapshot(f.hl)
            code, out, _ = self.run_cli(["--hl-root", f.hl, "--tf-dir", f.tf, "--fork", f.fork, "--import-script", f.imp, "--rules", f.rules, "--list"])
            self.assertEqual(code, 0)
            self.assertIn("Summary by group", out)
            self.assertIn("  npcs ", out)
            self.assertIn("kept groups: none", out)
            self.assertIn("confirm token: ", out)
            self.assertEqual(before, snapshot(f.hl))


SCOPE_RETIRE = SCOPE_V2 + """\
group retired
retire maps/de_crossfire.bsp
retire maps/de_crossfire.txt
retire overviews/crossfire.*
"""


class RetireP15by1(unittest.TestCase):
    """P15by.1: the `retire` directive and --only-group."""

    def build(self, t):
        f = fake_v2(t, SCOPE_RETIRE)
        f.v("maps/de_crossfire.bsp", make_bsp(""))
        f.v("maps/de_crossfire.txt", b"txt")
        f.v("overviews/crossfire.bmp", b"bmp")
        f.v("maps/de_dust.bsp", make_bsp(""))
        f.v("sound/zombie/a.wav")
        return f

    def run_cli(self, argv):
        out, err = io.StringIO(), io.StringIO()
        with redirect_stdout(out), redirect_stderr(err):
            code = hua.main(argv)
        return code, out.getvalue(), err.getvalue()

    def args(self, f, *extra):
        return ["--hl-root", f.hl, "--tf-dir", f.tf, "--fork", f.fork, "--import-script", f.imp, "--rules", f.rules] + list(extra)

    def test_retire_under_maps_is_candidate(self):
        with tempfile.TemporaryDirectory() as t:
            f = self.build(t)
            res = hua.build_list(f.hl, f.tf, f.fork, f.imp, f.rules)
            self.assertIn("maps/de_crossfire.bsp", res.remove)
            self.assertIn("maps/de_crossfire.txt", res.remove)
            self.assertIn("overviews/crossfire.bmp", res.remove)
            self.assertNotIn("maps/de_dust.bsp", res.remove)          # maps/ stays a never-candidate folder
            self.assertEqual(res.groups["maps/de_crossfire.bsp"], ["retired"])

    def test_retire_ignores_references(self):
        with tempfile.TemporaryDirectory() as t:
            f = self.build(t)
            # a map that names the file and a mod text that names it: still listed
            f.v("maps/other.bsp", make_bsp('{ "classname" "worldspawn" "model" "maps/de_crossfire.bsp" }'))
            with open(os.path.join(f.tf, "list.txt"), "w") as fh:
                fh.write("maps/de_crossfire.bsp\n")
            res = hua.build_list(f.hl, f.tf, f.fork, f.imp, f.rules)
            self.assertIn("maps/de_crossfire.bsp", res.remove)
            self.assertNotIn("maps/de_crossfire.bsp", [k for k, _ in res.keep])

    def test_retire_outside_group_is_error(self):
        with tempfile.TemporaryDirectory() as t:
            p = write(os.path.join(t, "r.txt"), "retire maps/x.bsp\n")
            with self.assertRaises(ValueError):
                hua.load_scope(p)

    def test_only_group_filters_list_and_token(self):
        with tempfile.TemporaryDirectory() as t:
            f = self.build(t)
            full = hua.build_list(f.hl, f.tf, f.fork, f.imp, f.rules)
            part = hua.build_list(f.hl, f.tf, f.fork, f.imp, f.rules, (), "retired")
            self.assertEqual(part.remove, ["maps/de_crossfire.bsp", "maps/de_crossfire.txt", "overviews/crossfire.bmp"])
            self.assertIn("sound/zombie/a.wav", full.remove)
            tf_full = hua.confirm_token(hua.render_list(full, f.hl))
            tf_part = hua.confirm_token(hua.render_list(part, f.hl))
            self.assertNotEqual(tf_full, tf_part)
            q = os.path.join(t, "q")
            code, _, _ = self.run_cli(self.args(f, "--apply", "--only-group", "retired", "--quarantine", q, "--confirm", tf_full))
            self.assertEqual(code, hua.EXIT_CONFIRM)
            self.assertTrue(os.path.exists(os.path.join(f.valve, "maps", "de_crossfire.bsp")))
            code, out, _ = self.run_cli(self.args(f, "--list", "--only-group", "retired"))
            self.assertEqual(code, 0)
            self.assertIn("confirm token: " + tf_part, out)
            self.assertNotIn("zombie", out.split("In-scope files")[0])

    def test_only_group_unknown(self):
        with tempfile.TemporaryDirectory() as t:
            f = self.build(t)
            code, _, err = self.run_cli(self.args(f, "--list", "--only-group", "nonsense"))
            self.assertEqual(code, hua.EXIT_USAGE)
            self.assertIn("unknown group", err)

    def test_apply_and_restore_retired(self):
        with tempfile.TemporaryDirectory() as t:
            f = self.build(t)
            part = hua.build_list(f.hl, f.tf, f.fork, f.imp, f.rules, (), "retired")
            token = hua.confirm_token(hua.render_list(part, f.hl))
            q = os.path.join(t, "q")
            code, _, _ = self.run_cli(self.args(f, "--apply", "--only-group", "retired", "--quarantine", q, "--confirm", token))
            self.assertEqual(code, 0)
            for rel in part.remove:
                self.assertFalse(os.path.exists(os.path.join(f.valve, rel)))
            self.assertTrue(os.path.exists(os.path.join(f.valve, "sound", "zombie", "a.wav")))      # other groups untouched
            self.assertTrue(os.path.exists(os.path.join(f.valve, "maps", "de_dust.bsp")))
            scope = hua.load_scope(f.rules)
            self.assertEqual(hua.restore_group("retired", q, scope), 3)
            with open(os.path.join(f.valve, "maps", "de_crossfire.bsp"), "rb") as fh:
                self.assertEqual(fh.read(), make_bsp(""))


if __name__ == "__main__":
    unittest.main()


class Determinism(unittest.TestCase):
    def test_token_does_not_depend_on_the_hash_seed(self):
        import subprocess
        with tempfile.TemporaryDirectory() as t:
            f = fake_v2(t)
            for i in range(6):
                f.v("sound/vox/w%d.wav" % i)
            f.v("sound/sentences.txt", "".join("S%d w%d\n" % (i, i) for i in range(6)))
            write(os.path.join(f.fork, "server", "live.cpp"), 'x("S0"); x("S1"); x("S2"); x("S3"); x("S4"); x("S5");\n')
            cmd = [sys.executable, os.path.join(os.path.dirname(os.path.abspath(hua.__file__)), "hl_unused_assets.py"), "--hl-root", f.hl, "--tf-dir", f.tf,
                   "--fork", f.fork, "--import-script", f.imp, "--rules", f.rules, "--list"]
            outs = []
            for seed in ("1", "2", "3"):
                env = dict(os.environ, PYTHONHASHSEED=seed)
                outs.append(subprocess.run(cmd, env=env, capture_output=True, text=True, check=True).stdout)
            self.assertEqual(outs[0], outs[1])
            self.assertEqual(outs[1], outs[2])
            self.assertIn("sentence", outs[0])
