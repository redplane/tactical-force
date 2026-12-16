"""List, quarantine and restore unused Half-Life assets in the dev install (P11k weapons, P11l minimal base). Standard library only.

CLI:
  hl_unused_assets.py --hl-root <dir> --tf-dir <dir> --fork <dir> --import-script <bat> --rules <txt> --list
                      [--kept-groups <file>] [--filter-header <tf_map_filter.h>]
  hl_unused_assets.py ... --apply --confirm <token> --quarantine <dir> [--manifest <file>]
  (--list and --apply take --only-group <name>: only that group's files are listed / moved; the token is the one of that filtered list)
  hl_unused_assets.py --restore <manifest>
  hl_unused_assets.py --rules <txt> --restore-group <group> --quarantine <dir>
  hl_unused_assets.py --rules <txt> --unkeep-group <group> --quarantine <dir>

--list changes nothing. --apply MOVES files (never deletes) and only runs when --confirm equals the token printed by --list
for the same install and code. --restore puts every manifest file back and refuses to overwrite a different file.
--restore-group brings one group back from every manifest in the quarantine (and marks it kept); --unkeep-group clears the mark.
Exit: 0 ok, 1 usage or unknown group, 6 scope inconsistent (dead code that could still spawn an unfiltered class),
8 missing or wrong confirm token, 9 a move or restore failed.
"""
from __future__ import annotations

import argparse
import collections
import fnmatch
import hashlib
import os
import re
import shutil
import struct
import sys
import time
from dataclasses import dataclass, field

EXIT_USAGE = 1
EXIT_SCOPE = 6
EXIT_CONFIRM = 8
EXIT_FAILED = 9

# Paths the engine itself loads (FWGS hard-codes; the engine submodule is never scanned). P11k design 2.5, P11l design 2.7.
ENGINE_PATTERNS = [
    "sound/player/pl_shell%d.wav",
    "sound/weapons/ric%d.wav",
    "sound/weapons/explode%d.wav",
    "sound/weapons/sshell%d.wav",
    "models/player.mdl",
    "sprites/muzzleflash1.spr",
    "sprites/muzzleflash2.spr",
    "sprites/muzzleflash3.spr",
    "sprites/richo1.spr",
    "sprites/shellchrome.spr",
    "sprites/dot.spr",
    "sprites/laserbeam.spr",
    "sprites/animglow01.spr",
    "models/player/%s/%s.mdl",   # the menu's player-setup preview (ignored as a pattern: the folder is protected instead)
]

LITERAL_EXTS = (".mdl", ".wav", ".spr", ".txt")
TF_HINT_GROUPS = ("npcs", "items", "grenades", "voice")   # groups that also need +tf_hl_allow


@dataclass
class Group:
    name: str
    patterns: list = field(default_factory=list)
    dead: list = field(default_factory=list)       # fork-relative globs of code that is dead while the group is out
    live: list = field(default_factory=list)       # exceptions to dead
    literals: list = field(default_factory=list)   # string literals that only dead code uses
    retires: list = field(default_factory=list)    # P15by.1: globs that are candidates even under a never-candidate folder and when referenced


class Scope:
    def __init__(self, patterns, keeps, protects=None, groups=None, order=None):
        self.patterns = patterns        # every candidate glob, flattened over the groups
        self.keeps = keeps
        self.protects = protects or []
        self.groups = groups if groups is not None else {}
        self.order = order or list(self.groups)


class Refs:
    """A set of referenced paths: exact names and %d patterns (compiled to regular expressions)."""

    def __init__(self):
        self.exact = {}      # path -> reason
        self.patterns = []   # (compiled regex, reason)

    def add(self, path, reason):
        p = norm(path)
        if "%s" in p:
            return  # bare %s wildcards are resolved through .txt files and sequence groups, scanned separately
        if "%d" in p or "%i" in p:
            rx = re.escape(p).replace(re.escape("%d"), "[0-9]+").replace(re.escape("%i"), "[0-9]+")
            self.patterns.append((re.compile("^" + rx + "$"), reason))
        else:
            self.exact.setdefault(p, reason)

    def match(self, path):
        p = norm(path)
        if p in self.exact:
            return self.exact[p]
        for rx, reason in self.patterns:
            if rx.match(p):
                return reason
        return None

    def update(self, other):
        for k, v in other.exact.items():
            self.exact.setdefault(k, v)
        self.patterns.extend(other.patterns)


def norm(path):
    return path.replace("\\", "/").lstrip("/").lower()


def with_sound_prefix(path):
    p = norm(path)
    return p if p.startswith("sound/") else "sound/" + p


# ---- scope -----------------------------------------------------------------

def load_scope(rules_path):
    """v1 lines (a glob or `keep <path>`) before any `group` line belong to the group 'default'. v2 adds `protect <glob>`,
    `group <name>` and the group-scoped `dead-code`, `live-code` and `dead-literal` directives."""
    patterns, keeps, protects = [], [], []
    groups = collections.OrderedDict()
    cur = None
    with open(rules_path, encoding="utf-8") as f:
        for lineno, raw in enumerate(f, 1):
            line = raw.split("#", 1)[0].strip()
            if not line:
                continue
            words = line.split()
            head = words[0]
            where = "%s:%d" % (rules_path, lineno)
            if head == "keep" and len(words) == 2:
                keeps.append(norm(words[1]))
            elif head == "protect" and len(words) == 2:
                protects.append(norm(words[1]))
            elif head == "group" and len(words) == 2:
                if words[1] in groups:
                    raise ValueError("%s: repeated group: %s" % (where, words[1]))
                cur = Group(words[1])
                groups[words[1]] = cur
            elif head == "retire" and len(words) == 2:
                if cur is None:
                    raise ValueError("%s: retire outside a group" % where)
                cur.retires.append(norm(words[1]))
                cur.patterns.append(norm(words[1]))
                patterns.append(norm(words[1]))
            elif head in ("dead-code", "live-code", "dead-literal") and len(words) == 2:
                if cur is None:
                    raise ValueError("%s: %s outside a group" % (where, head))
                if head == "dead-code":
                    cur.dead.append(words[1].replace("\\", "/").lower())
                elif head == "live-code":
                    cur.live.append(words[1].replace("\\", "/").lower())
                else:
                    cur.literals.append(norm(words[1]))
            elif len(words) == 1:
                if cur is None:
                    cur = Group("default")
                    groups["default"] = cur
                cur.patterns.append(norm(head))
                patterns.append(norm(head))
            else:
                raise ValueError("%s: unknown directive: %s" % (where, line))
    return Scope(patterns, keeps, protects, groups, list(groups))


def is_protected(scope, rel):
    return any(fnmatch.fnmatchcase(rel, p) for p in scope.protects)


def is_retired(scope, rel):
    """P15by.1: a `retire` glob matches (a candidate that no reference keeps)."""
    rel = norm(rel)
    return any(fnmatch.fnmatchcase(rel, g) for grp in scope.groups.values() for g in grp.retires)


def pattern_group(scope, rel):
    """The first group whose candidate glob matches; None if the path is protected or no group matches."""
    rel = norm(rel)
    if is_protected(scope, rel):
        return None
    for name in scope.order:
        if any(fnmatch.fnmatchcase(rel, pat) for pat in scope.groups[name].patterns):
            return name
    return None


def candidates(hl_root, scope):
    """Lower-case '/' paths (relative to valve/) of files that match the scope and are not protected. Case-insensitive."""
    base = os.path.join(hl_root, "valve")
    found = set()
    for dirpath, _dirs, files in os.walk(base):
        for name in files:
            rel = norm(os.path.relpath(os.path.join(dirpath, name), base))
            if any(fnmatch.fnmatchcase(rel, pat) for pat in scope.patterns) and not is_protected(scope, rel):
                found.add(rel)
    return found


# ---- reference sources -----------------------------------------------------

_LITERAL = re.compile(r'"([^"\\\n]*)"')


def _matches(rel, globs):
    return any(fnmatch.fnmatchcase(rel, g) for g in globs)


def scan_fork(fork_dir, dead=(), live=(), dead_literals=()):
    """Yield (fork-relative path, [string literals]) for every live source file of server, client, game_shared and common.
    A file is dead when its path matches a `dead` glob and no `live` glob; literals in dead_literals are dropped."""
    dead_lits = {norm(x) for x in dead_literals}
    for sub in ("server", "client", "game_shared", "common"):
        for dirpath, _dirs, files in os.walk(os.path.join(fork_dir, sub)):
            for name in files:
                if not name.lower().endswith((".cpp", ".h", ".hpp", ".c")):
                    continue
                full = os.path.join(dirpath, name)
                rel = os.path.relpath(full, fork_dir).replace("\\", "/").lower()
                if _matches(rel, dead) and not _matches(rel, live):
                    continue
                try:
                    with open(full, encoding="latin-1") as f:
                        text = f.read()
                except OSError:
                    continue
                yield rel, [lit for lit in _LITERAL.findall(text) if norm(lit) not in dead_lits]


def code_refs(fork_dir, dead=(), live=(), dead_literals=()):
    refs = Refs()
    for _rel, lits in scan_fork(fork_dir, dead, live, dead_literals):
        for lit in lits:
            if lit.lower().endswith(LITERAL_EXTS) and len(lit) > 4:
                for path in expand_literal(lit):
                    refs.add(path, "code reference: " + lit)
    return refs


def code_strings(fork_dir, dead=(), live=(), dead_literals=()):
    out = []
    for _rel, lits in scan_fork(fork_dir, dead, live, dead_literals):
        out.extend(lits)
    return out


def expand_literal(lit):
    """A code literal may be relative to sound/ (waves) or a full path."""
    p = norm(lit)
    if p.endswith(".wav"):
        return [p, with_sound_prefix(p)]
    return [p]


def engine_refs():
    refs = Refs()
    for p in ENGINE_PATTERNS:
        refs.add(p, "engine hard-coded path")
    return refs


def read_entity_lump(path):
    with open(path, "rb") as f:
        data = f.read()
    if len(data) < 8:
        raise ValueError("%s: truncated BSP header" % path)
    version, ofs, length = struct.unpack_from("<iii", data, 0)
    if ofs < 0 or length < 0 or ofs + length > len(data):
        raise ValueError("%s: truncated entity lump" % path)
    return data[ofs:ofs + length].split(b"\0", 1)[0].decode("latin-1")


_KV = re.compile(r'"([^"]*)"\s+"([^"]*)"')


def bsp_values(paths):
    return [v for path in paths for _k, v in _KV.findall(read_entity_lump(path))]


def bsp_refs(paths):
    refs = Refs()
    for path in paths:
        for _k, value in _KV.findall(read_entity_lump(path)):
            v = value.lstrip("*!")
            low = v.lower()
            if low.endswith((".mdl", ".spr")):
                refs.add(v, "map " + os.path.basename(path))
            elif low.endswith(".wav"):
                for p in expand_literal(v):
                    refs.add(p, "map " + os.path.basename(path))
    return refs


def sprite_list_refs(txt_paths):
    refs = Refs()
    for path in txt_paths:
        try:
            with open(path, encoding="latin-1") as f:
                lines = f.read().splitlines()
        except OSError:
            continue
        for line in lines[1:]:
            line = line.strip()
            if not line or line.startswith("//"):
                continue
            cols = line.split()
            if len(cols) >= 3:
                refs.add("sprites/" + cols[2] + ".spr", "HUD list " + os.path.basename(path))
    return refs


def sentence_refs(sentences_txt):
    """P11k behaviour: every word of every sentence is referenced. P11l uses sentence_table + referenced_sentences instead."""
    refs = Refs()
    try:
        with open(sentences_txt, encoding="latin-1") as f:
            lines = f.read().splitlines()
    except OSError:
        return refs
    for line in lines:
        line = line.strip()
        if not line or line.startswith("//"):
            continue
        cols = line.split()
        for word in cols[1:]:
            word = re.sub(r"\([^)]*\)", "", word).strip(",")
            if not word:
                continue
            folder_word = word if "/" in word else "vox/" + word
            refs.add("sound/" + folder_word + ".wav", "sentences.txt")
    return refs


def sentence_table(sentences_txt):
    """NAME -> [sound/<folder>/<word>.wav]. A `folder/` word sets the folder for the words after it (the engine's rule);
    (...) modifiers and the , . ! endings are removed."""
    table = collections.OrderedDict()
    try:
        with open(sentences_txt, encoding="latin-1") as f:
            lines = f.read().splitlines()
    except OSError:
        return table
    for line in lines:
        line = line.strip()
        if not line or line.startswith("//"):
            continue
        cols = line.split()
        folder = "vox"
        words = []
        for w in cols[1:]:
            w = re.sub(r"\([^)]*\)", "", w).strip(",.!")
            if not w:
                continue
            if "/" in w:
                folder, w = w.rsplit("/", 1)
                if not w:
                    continue
            words.append("sound/%s/%s.wav" % (folder.lower(), w.lower()))
        table[cols[0].upper()] = words
    return table


def referenced_sentences(table, strings):
    """The sentence names that some string selects: the name itself, `!NAME`, or a group name (the name without its
    trailing digits). Strings shorter than 2 characters never match."""
    groups = collections.defaultdict(list)
    for name in table:
        groups[name.rstrip("0123456789")].append(name)
    out = set()
    for s in strings:
        t = s.strip().lstrip("!").upper()
        if len(t) < 2:
            continue
        if t in table:
            out.add(t)
        if t in groups:
            out.update(groups[t])
    return out


_TEXT_TOKEN = re.compile(r'[A-Za-z0-9_\-/\\.()]+\.(?:wav|mdl|spr)', re.I)


def tf_text_refs(tf_dir):
    """Tokens ending in .wav/.mdl/.spr in the mod's text files (materials.def, particles, ...). It skips bin/."""
    refs = Refs()
    for dirpath, dirs, files in os.walk(tf_dir):
        dirs[:] = [d for d in dirs if d.lower() not in ("bin", "minimap_dump")]
        for name in files:
            if not name.lower().endswith((".txt", ".def", ".mat", ".lst", ".scr")):
                continue
            try:
                with open(os.path.join(dirpath, name), encoding="latin-1", errors="replace") as f:
                    text = f.read()
            except OSError:
                continue
            for tok in _TEXT_TOKEN.findall(text):
                for p in expand_literal(tok):
                    refs.add(p, "mod text file " + name)
    return refs


_IDST_CACHE = {}


def _model_event_pairs(path):
    if path in _IDST_CACHE:
        return _IDST_CACHE[path]
    out = []
    try:
        with open(path, "rb") as f:
            data = f.read()
    except OSError:
        data = b""
    if len(data) >= 168 and data[:4] == b"IDST":
        numseq, seqindex = struct.unpack_from("<ii", data, 160)
        for i in range(numseq):
            base = seqindex + i * 176
            if base < 0 or base + 176 > len(data):
                break
            numevents, eventindex = struct.unpack_from("<ii", data, base + 48)
            for e in range(numevents):
                eo = eventindex + e * 76
                if eo < 0 or eo + 76 > len(data):
                    break
                _frame, event = struct.unpack_from("<ii", data, eo)
                opt = data[eo + 12:eo + 76].split(b"\0", 1)[0].decode("latin-1").strip()
                out.append((event, opt))
    _IDST_CACHE[path] = out
    return out


def model_events(path):
    """Event options (event 5004 sounds and any .mdl/.spr option) of an IDST model; [] for anything else."""
    out = []
    for event, opt in _model_event_pairs(path):
        if event == 5004 and opt:
            out.append(opt)
        elif opt.lower().endswith((".mdl", ".spr")):
            out.append(opt)
    return out


def model_event_refs(mdl_paths):
    refs = Refs()
    for path in mdl_paths:
        for opt in model_events(path):
            low = opt.lower()
            if low.endswith(".wav") or "." not in os.path.basename(low):
                for p in expand_literal(opt if low.endswith(".wav") else opt + ".wav"):
                    refs.add(p, "event of " + os.path.basename(path))
            else:
                refs.add(opt, "event of " + os.path.basename(path))
    return refs


_ROW = re.compile(r'call\s+:row\s+"([^"]+)"', re.I)


def import_sources(import_script):
    """HL sources of the dev-asset import (%HL_ROOT%\\valve\\..., %HLV%\\..., %AMMO%\\...); CS and add-on rows are ignored."""
    refs = Refs()
    with open(import_script, encoding="latin-1") as f:
        for line in f:
            m = _ROW.search(line)
            if not m:
                continue
            src = m.group(1).replace("\\", "/")
            low = src.lower()
            if low.startswith("%hl_root%/valve/"):
                rel = src[len("%HL_ROOT%/valve/"):]
            elif low.startswith("%hlv%/"):
                rel = src[len("%HLV%/"):]
            elif low.startswith("%ammo%/"):
                rel = "models/" + src[len("%AMMO%/"):]
            else:
                continue
            refs.add(rel, "import source (" + os.path.basename(import_script) + ")")
    return refs


# ---- classification --------------------------------------------------------

@dataclass
class Result:
    remove: list = field(default_factory=list)   # sorted rel paths
    keep: list = field(default_factory=list)     # sorted (rel path, reason)
    groups: dict = field(default_factory=dict)   # rel path -> [group names] (P11l)
    kept_groups: list = field(default_factory=list)
    only_group: str = ""


def collect_models(base_dir):
    out = {}
    root = os.path.join(base_dir, "models")
    for dirpath, _dirs, files in os.walk(root):
        for name in files:
            if name.lower().endswith(".mdl"):
                full = os.path.join(dirpath, name)
                out[norm(os.path.relpath(full, base_dir))] = full
    return out


def refs_match(refs, cand):
    reason = refs.match(cand)
    if reason:
        return reason
    if cand.endswith(".wav") and cand.startswith("sound/"):
        return refs.match(cand[len("sound/"):])
    return None


def classify(cands, refs, scope, hl_root, tf_dir=None, sentences=None, strings=()):
    """Remove everything in cands that no reference keeps. A kept model keeps the sounds in its own events; a model's 'T'
    companion stays whenever its base model stays (a kept candidate or an existing model that is not a candidate); a sentence
    that a string or an event option selects keeps its words. All iterated until nothing changes."""
    base = os.path.join(hl_root, "valve")
    valve_models = collect_models(base)
    tf_models = collect_models(tf_dir) if tf_dir else {}
    keep = {}
    for c in sorted(cands):
        if c in scope.keeps:
            keep[c] = "always keep (scope file)"
    local = Refs()
    local.update(refs)
    seen_models = set()
    opts = []
    changed = True
    while changed:
        changed = False
        if sentences:
            srefs = Refs()
            for name in sorted(referenced_sentences(sentences, list(strings) + opts)):
                for w in sentences[name]:
                    srefs.add(w, "sentence " + name)
            local_now = Refs()
            local_now.update(local)
            local_now.update(srefs)
        else:
            local_now = local
        for c in sorted(cands):
            if c in keep:
                continue
            reason = refs_match(local_now, c)
            if not reason and c.endswith("t.mdl"):
                b = c[:-5] + ".mdl"
                if b in keep or (b not in cands and b in valve_models):
                    reason = "companion of " + b
            if reason:
                keep[c] = reason
                changed = True
        # events of every model that stays: non-candidate HL models, TF models and kept candidates
        stay = {}
        for m, p in valve_models.items():
            if m not in cands or m in keep:
                stay[m] = p
        stay.update({"tf:" + m: p for m, p in tf_models.items()})
        new = [p for m, p in stay.items() if m not in seen_models]
        for m in stay:
            seen_models.add(m)
        if new:
            before = (len(local.exact), len(local.patterns), len(opts))
            local.update(model_event_refs(new))
            for p in new:
                opts.extend(opt for _e, opt in _model_event_pairs(p) if opt)
            if (len(local.exact), len(local.patterns), len(opts)) != before:
                changed = True
    result = Result()
    for c in sorted(cands):
        if c in keep:
            result.keep.append((c, keep[c]))
        else:
            result.remove.append(c)
    return result


class Scan:
    """Everything the classification needs, read once: the static references, the maps' strings, the sentence table and the
    live code literals of the fork for any choice of dead groups."""

    def __init__(self, hl_root, tf_dir, fork, import_script, scope):
        self.hl_root, self.tf_dir, self.fork, self.scope = hl_root, tf_dir, fork, scope
        base = os.path.join(hl_root, "valve")
        maps = []
        for d in (os.path.join(base, "maps"), os.path.join(tf_dir, "maps")):
            if os.path.isdir(d):
                maps += [os.path.join(d, n) for n in sorted(os.listdir(d)) if n.lower().endswith(".bsp")]
        self.static = Refs()
        self.static.update(engine_refs())
        self.static.update(bsp_refs(maps))
        lists = [os.path.join(base, "sprites", "hud.txt")]
        spr = os.path.join(tf_dir, "sprites")
        if os.path.isdir(spr):
            lists += [os.path.join(spr, n) for n in sorted(os.listdir(spr)) if n.lower().endswith(".txt")]
        self.static.update(sprite_list_refs(lists))
        self.static.update(import_sources(import_script))
        self.static.update(tf_text_refs(tf_dir))
        self.bsp_strings = bsp_values(maps)
        self.sentences = sentence_table(os.path.join(base, "sound", "sentences.txt"))
        self.files = {}   # fork-relative path -> literals (all of them; dead literals are dropped per computation)
        for rel, lits in scan_fork(fork):
            self.files[rel] = lits

    def keep_map(self, cands, dead_groups):
        scope = self.scope
        dead, live, lits = [], [], []
        for g in dead_groups:
            grp = scope.groups[g]
            dead += grp.dead
            live += grp.live
            lits += grp.literals
        dead_lits = {norm(x) for x in lits}
        refs = Refs()
        refs.update(self.static)
        strings = list(self.bsp_strings)
        for rel, flits in self.files.items():
            if _matches(rel, dead) and not _matches(rel, live):
                continue
            for lit in flits:
                if norm(lit) in dead_lits:
                    continue
                strings.append(lit)
                if lit.lower().endswith(LITERAL_EXTS) and len(lit) > 4:
                    for p in expand_literal(lit):
                        refs.add(p, "code reference: " + lit)
        res = classify(cands, refs, scope, self.hl_root, self.tf_dir, self.sentences, strings)
        keep = dict(res.keep)
        return keep


def dead_groups_of(scope, kept_groups):
    return [g for g in scope.order if g not in kept_groups and (scope.groups[g].dead or scope.groups[g].literals)]


def attribute_groups(removed, cands_group, scan, dead_groups, cands):
    """rel -> [pattern group] + every group whose dead code, if it were live, would keep the file."""
    needed = collections.defaultdict(set)
    removed_set = set(removed)
    for g in dead_groups:
        keep = scan.keep_map(cands, [x for x in dead_groups if x != g])
        for c in removed_set:
            if c in keep:
                needed[c].add(g)
    out = {}
    for c in removed:
        first = cands_group[c]
        out[c] = [first] + sorted(g for g in needed[c] if g != first)
    return out


def check_dead_code(fork_dir, scope, filter_header, kept_groups=()):
    """Every LINK_ENTITY_TO_CLASS name in a dead file must be a row of the filter header (either list). One message per
    violation: dead code that can still spawn would be reading files that are about to be removed."""
    with open(filter_header, encoding="latin-1") as f:
        header = f.read().lower()
    rows = set(re.findall(r"x\(\s*([a-z0-9_]+)\s*,", header))
    problems = []
    for g in scope.order:
        if g in kept_groups:
            continue
        grp = scope.groups[g]
        if not grp.dead:
            continue
        for dirpath, _dirs, files in os.walk(fork_dir):
            for name in files:
                if not name.lower().endswith((".cpp", ".h")):
                    continue
                full = os.path.join(dirpath, name)
                rel = os.path.relpath(full, fork_dir).replace("\\", "/").lower()
                if not (_matches(rel, grp.dead) and not _matches(rel, grp.live)):
                    continue
                with open(full, encoding="latin-1") as f:
                    text = f.read()
                for cls in re.findall(r"LINK_ENTITY_TO_CLASS\(\s*([A-Za-z0-9_]+)\s*,", text):
                    if cls.lower() not in rows:
                        problems.append("%s: group %s: dead file %s exports %s, which is not filtered" % (
                            os.path.basename(filter_header), g, rel, cls))
    return problems


def gather_refs(hl_root, tf_dir, fork, import_script):
    """P11k reference set (kept for its tests): code, engine, maps, HUD lists, every sentence word and the import."""
    base = os.path.join(hl_root, "valve")
    refs = Refs()
    refs.update(code_refs(fork))
    refs.update(engine_refs())
    maps = []
    for d in (os.path.join(base, "maps"), os.path.join(tf_dir, "maps")):
        if os.path.isdir(d):
            maps += [os.path.join(d, n) for n in sorted(os.listdir(d)) if n.lower().endswith(".bsp")]
    refs.update(bsp_refs(maps))
    lists = [os.path.join(base, "sprites", "hud.txt")]
    spr = os.path.join(tf_dir, "sprites")
    if os.path.isdir(spr):
        lists += [os.path.join(spr, n) for n in sorted(os.listdir(spr)) if n.lower().startswith("weapon_") and n.lower().endswith(".txt")]
    refs.update(sprite_list_refs(lists))
    refs.update(sentence_refs(os.path.join(base, "sound", "sentences.txt")))
    refs.update(import_sources(import_script))
    return refs


def read_kept_groups(path):
    if not path or not os.path.isfile(path):
        return []
    with open(path, encoding="utf-8") as f:
        return sorted({line.strip() for line in f if line.strip() and not line.startswith("#")})


def write_kept_groups(path, groups):
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write("# groups brought back (kept): the list does not propose their files again until --unkeep-group\n")
        for g in sorted(set(groups)):
            f.write(g + "\n")


def build_list(hl_root, tf_dir, fork, import_script, rules, kept_groups=(), only_group=None):
    scope = load_scope(rules)
    if only_group is not None and only_group not in scope.groups:
        raise ValueError("unknown group: %s" % only_group)
    kept = [g for g in kept_groups if g in scope.groups]
    cands = candidates(hl_root, scope)
    cgroup = {c: pattern_group(scope, c) for c in cands}
    if only_group is not None:
        cands = {c for c in cands if cgroup[c] == only_group}
    listed = {c for c in cands if cgroup[c] not in kept}
    scan = Scan(hl_root, tf_dir, fork, import_script, scope)
    dead = dead_groups_of(scope, kept)
    keep = scan.keep_map(listed, dead)
    result = Result(kept_groups=sorted(kept), only_group=only_group or "")
    for c in sorted(cands):
        if cgroup[c] in kept:
            result.keep.append((c, "group kept: " + cgroup[c]))
        elif c in keep and not is_retired(scope, c):
            result.keep.append((c, keep[c]))
        else:
            result.remove.append(c)
    result.keep.sort()
    if len(scope.groups) > 1 or "default" not in scope.groups:
        result.groups = attribute_groups(result.remove, cgroup, scan, dead, listed)
    return result


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def render_list(result, hl_root):
    """The text --list prints. Its SHA-256 (without the final token line) is the confirmation token."""
    base = os.path.join(hl_root, "valve")
    lines = ["Files that nothing references any more (would be MOVED to the quarantine):"]
    total = 0
    by_group = collections.OrderedDict()
    for rel in result.remove:
        size = os.path.getsize(os.path.join(base, rel))
        total += size
        grp = ",".join(result.groups.get(rel, []))
        lines.append("  remove %9d  valve/%s%s" % (size, rel, ("  [%s]" % grp) if grp else ""))
        row = by_group.setdefault(grp or "-", [0, 0])
        row[0] += 1
        row[1] += size
    lines.append("")
    lines.append("In-scope files that stay, with the reason:")
    for rel, reason in result.keep:
        lines.append("  keep   valve/%s  (%s)" % (rel, reason))
    lines.append("")
    if result.groups:
        lines.append("Summary by group (a file shared by two groups is its own row):")
        for grp in sorted(by_group):
            n, b = by_group[grp]
            lines.append("  %-24s %6d files %12d bytes" % (grp, n, b))
        lines.append("")
    lines.append("kept groups: %s" % (", ".join(result.kept_groups) if result.kept_groups else "none"))
    if result.only_group:
        lines.append("only group: %s" % result.only_group)
    lines.append("%d files, %d bytes would be moved" % (len(result.remove), total))
    return "\n".join(lines) + "\n"


def confirm_token(text):
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


# ---- apply / restore -------------------------------------------------------

def inside(path, parent):
    a = os.path.normcase(os.path.abspath(path))
    b = os.path.normcase(os.path.abspath(parent))
    return a == b or a.startswith(b + os.sep)


def apply_moves(remove, hl_root, quarantine, manifest, groups=None):
    """MOVE each file to <quarantine>/valve/<same relative path>. Never deletes. The manifest is written as it goes, so a
    failure part-way still leaves a manifest of what was moved. groups (rel -> [names]) adds a 4th column."""
    if inside(quarantine, hl_root):
        raise ValueError("the quarantine must not be inside the Half-Life install")
    base = os.path.join(hl_root, "valve")
    os.makedirs(os.path.dirname(os.path.abspath(manifest)), exist_ok=True)
    with open(manifest, "w", encoding="utf-8") as m:
        m.write("# hl_unused_assets manifest\n# hl_root\t%s\n# quarantine\t%s\n" % (os.path.abspath(hl_root), os.path.abspath(quarantine)))
        m.flush()
        for rel in remove:
            src = os.path.join(base, rel)
            dst = os.path.join(quarantine, "valve", rel)
            digest = sha256_file(src)
            size = os.path.getsize(src)
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            if os.path.exists(dst):
                raise FileExistsError(dst)
            shutil.move(src, dst)
            line = "%s\t%d\t%s" % (rel, size, digest)
            if groups and groups.get(rel):
                line += "\t" + ",".join(groups[rel])
            m.write(line + "\n")
            m.flush()
    return len(remove)


def _parse_manifest(manifest):
    hl_root = quarantine = None
    entries = []   # (rel, size, digest, groups or None)
    with open(manifest, encoding="utf-8") as f:
        for line in f:
            line = line.rstrip("\n")
            if line.startswith("# hl_root\t"):
                hl_root = line.split("\t", 1)[1]
            elif line.startswith("# quarantine\t"):
                quarantine = line.split("\t", 1)[1]
            elif line and not line.startswith("#"):
                cols = line.split("\t")
                entries.append((cols[0], int(cols[1]), cols[2], cols[3].split(",") if len(cols) > 3 and cols[3] else None))
    if not hl_root or not quarantine:
        raise ValueError("manifest has no hl_root or quarantine header")
    return hl_root, quarantine, entries


def read_manifest(manifest):
    hl_root, quarantine, entries = _parse_manifest(manifest)
    return hl_root, quarantine, [(rel, size, digest) for rel, size, digest, _g in entries]


def read_manifest_groups(manifest, scope=None):
    """rel -> [groups]. A manifest without the 4th column (P11k) gives the pattern group of the current scope."""
    _hl, _q, entries = _parse_manifest(manifest)
    out = {}
    for rel, _size, _digest, groups in entries:
        if groups is None:
            g = pattern_group(scope, rel) if scope is not None else None
            groups = [g or "weapons"]
        out[rel] = groups
    return out


def restore_files(manifest):
    hl_root, quarantine, entries = read_manifest(manifest)
    base = os.path.join(hl_root, "valve")
    # check everything first, so a refusal leaves the install and the quarantine untouched
    for rel, _size, digest in entries:
        src = os.path.join(quarantine, "valve", rel)
        dst = os.path.join(base, rel)
        if not os.path.isfile(src):
            raise FileNotFoundError(src)
        if sha256_file(src) != digest:
            raise ValueError("checksum mismatch in the quarantine: " + src)
        if os.path.exists(dst):
            raise FileExistsError(dst)
    for rel, _size, _digest in entries:
        src = os.path.join(quarantine, "valve", rel)
        dst = os.path.join(base, rel)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.move(src, dst)
    return len(entries)


def _manifests(quarantine_dir):
    return sorted(os.path.join(quarantine_dir, n) for n in os.listdir(quarantine_dir)
                  if n.startswith("manifest-") and n.endswith(".txt"))


def _rewrite_manifest(path, hl_root, quarantine, entries):
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as m:
        m.write("# hl_unused_assets manifest\n# hl_root\t%s\n# quarantine\t%s\n" % (hl_root, quarantine))
        for rel, size, digest, groups in entries:
            line = "%s\t%d\t%s" % (rel, size, digest)
            if groups:
                line += "\t" + ",".join(groups)
            m.write(line + "\n")
    os.replace(tmp, path)


def kept_groups_path(quarantine_dir):
    return os.path.join(quarantine_dir, "kept-groups.txt")


def restore_group(group, quarantine_dir, scope):
    """Bring every file of `group` back from every manifest in the quarantine (byte for byte; refuses to overwrite a different
    file; checks everything first). The manifests are rewritten without those entries, so a later full --restore still works,
    and the group is marked kept. A file listed in two manifests (a restore followed by a second move) is moved once."""
    if group not in scope.groups:
        raise ValueError("unknown group: %s" % group)
    plan = collections.OrderedDict()   # rel -> (hl_root, quarantine, digest)
    parsed = []
    for man in _manifests(quarantine_dir):
        hl_root, quarantine, entries = _parse_manifest(man)
        parsed.append((man, hl_root, quarantine, entries))
        for rel, _size, digest, groups in entries:
            gl = groups if groups is not None else [pattern_group(scope, rel) or "weapons"]
            if group not in gl:
                continue
            if rel in plan and plan[rel][2] != digest:
                raise ValueError("two manifests disagree about %s" % rel)
            plan.setdefault(rel, (hl_root, quarantine, digest))
    for rel, (hl_root, quarantine, digest) in plan.items():
        src = os.path.join(quarantine, "valve", rel)
        dst = os.path.join(hl_root, "valve", rel)
        if not os.path.isfile(src):
            raise FileNotFoundError(src)
        if sha256_file(src) != digest:
            raise ValueError("checksum mismatch in the quarantine: " + src)
        if os.path.exists(dst):
            raise FileExistsError(dst)
    for rel, (hl_root, quarantine, _digest) in plan.items():
        src = os.path.join(quarantine, "valve", rel)
        dst = os.path.join(hl_root, "valve", rel)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.move(src, dst)
    for man, hl_root, quarantine, entries in parsed:
        rest = [e for e in entries if e[0] not in plan]
        if len(rest) != len(entries):
            _rewrite_manifest(man, hl_root, quarantine, rest)
    write_kept_groups(kept_groups_path(quarantine_dir), read_kept_groups(kept_groups_path(quarantine_dir)) + [group])
    return len(plan)


def unkeep_group(group, quarantine_dir):
    kept = read_kept_groups(kept_groups_path(quarantine_dir))
    if group not in kept:
        raise ValueError("group is not kept: %s" % group)
    write_kept_groups(kept_groups_path(quarantine_dir), [g for g in kept if g != group])


# ---- CLI -------------------------------------------------------------------

def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--hl-root")
    ap.add_argument("--tf-dir")
    ap.add_argument("--fork")
    ap.add_argument("--import-script")
    ap.add_argument("--rules")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--apply", action="store_true")
    ap.add_argument("--confirm", default="")
    ap.add_argument("--quarantine")
    ap.add_argument("--manifest")
    ap.add_argument("--restore")
    ap.add_argument("--kept-groups")
    ap.add_argument("--filter-header")
    ap.add_argument("--restore-group")
    ap.add_argument("--unkeep-group")
    ap.add_argument("--only-group")
    a = ap.parse_args(argv)

    if a.restore:
        try:
            n = restore_files(a.restore)
        except (OSError, ValueError) as e:
            print("restore failed: %s" % e, file=sys.stderr)
            return EXIT_FAILED
        print("restored %d files" % n)
        return 0

    if a.restore_group or a.unkeep_group:
        if not a.rules or not a.quarantine:
            print("missing --rules or --quarantine", file=sys.stderr)
            return EXIT_USAGE
        scope = load_scope(a.rules)
        group = a.restore_group or a.unkeep_group
        if group not in scope.groups:
            print("unknown group: %s (groups: %s)" % (group, ", ".join(scope.order)), file=sys.stderr)
            return EXIT_USAGE
        try:
            if a.restore_group:
                n = restore_group(group, a.quarantine, scope)
                print("restored %d files of group %s; the group is now kept" % (n, group))
                if group in TF_HINT_GROUPS:
                    print("now start the game with +tf_hl_allow %s (or add it to the existing value)" % group)
            else:
                unkeep_group(group, a.quarantine)
                print("group %s is no longer kept; the next --list proposes its files again (behind the same confirmation)" % group)
        except (OSError, ValueError) as e:
            print("failed: %s" % e, file=sys.stderr)
            return EXIT_FAILED
        return 0

    for need in ("hl_root", "tf_dir", "fork", "import_script", "rules"):
        if not getattr(a, need):
            print("missing --%s" % need.replace("_", "-"), file=sys.stderr)
            return EXIT_USAGE
    if a.apply and a.quarantine and inside(a.quarantine, a.hl_root):
        print("the quarantine must not be inside the Half-Life install", file=sys.stderr)
        return EXIT_USAGE
    kept = read_kept_groups(a.kept_groups)
    if a.filter_header:
        problems = check_dead_code(a.fork, load_scope(a.rules), a.filter_header, kept)
        if problems:
            for p in problems:
                print("scope inconsistent: " + p, file=sys.stderr)
            return EXIT_SCOPE
    try:
        result = build_list(a.hl_root, a.tf_dir, a.fork, a.import_script, a.rules, kept, a.only_group)
    except ValueError as e:
        print(str(e), file=sys.stderr)
        return EXIT_USAGE
    text = render_list(result, a.hl_root)
    token = confirm_token(text)

    if a.apply:
        if not a.quarantine:
            print("missing --quarantine", file=sys.stderr)
            return EXIT_USAGE
        if a.confirm != token:
            print("refused: TF_CLEAN_CONFIRM does not match the current list (run --list and confirm that list). Nothing moved.", file=sys.stderr)
            return EXIT_CONFIRM
        manifest = a.manifest or os.path.join(a.quarantine, "manifest-%s.txt" % time.strftime("%Y%m%d-%H%M%S"))
        try:
            n = apply_moves(result.remove, a.hl_root, a.quarantine, manifest, result.groups)
        except (OSError, ValueError) as e:
            print("move failed: %s (manifest %s lists what was moved)" % (e, manifest), file=sys.stderr)
            return EXIT_FAILED
        print("moved %d files; manifest %s" % (n, manifest))
        return 0

    sys.stdout.write(text)
    print("confirm token: " + token)
    return 0


if __name__ == "__main__":
    sys.exit(main())
