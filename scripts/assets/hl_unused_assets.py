"""List, quarantine and restore unused Half-Life weapon/ammo/HEV assets in the dev install (P11k). Standard library only.

CLI:
  hl_unused_assets.py --hl-root <dir> --tf-dir <dir> --fork <dir> --import-script <bat> --rules <txt> --list
  hl_unused_assets.py ... --apply --confirm <token> --quarantine <dir> [--manifest <file>]
  hl_unused_assets.py --restore <manifest>

--list changes nothing. --apply MOVES files (never deletes) and only runs when --confirm equals the token printed by --list
for the same install and code. --restore puts every manifest file back and refuses to overwrite a different file.
Exit: 0 ok, 1 usage, 8 missing or wrong confirm token, 9 a move or restore failed.
"""
from __future__ import annotations

import argparse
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
EXIT_CONFIRM = 8
EXIT_FAILED = 9

# Paths the engine itself loads (FWGS hard-codes; the engine submodule is never scanned). Design section 2.5.
ENGINE_PATTERNS = [
    "sound/player/pl_shell%d.wav",
    "sound/weapons/ric%d.wav",
    "sound/weapons/explode%d.wav",
    "sound/weapons/sshell%d.wav",
    "models/player.mdl",
]

LITERAL_EXTS = (".mdl", ".wav", ".spr", ".txt")


class Scope:
    def __init__(self, patterns, keeps):
        self.patterns = patterns
        self.keeps = keeps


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
    patterns, keeps = [], []
    with open(rules_path, encoding="utf-8") as f:
        for lineno, raw in enumerate(f, 1):
            line = raw.split("#", 1)[0].strip()
            if not line:
                continue
            if line.startswith("keep "):
                keeps.append(norm(line[5:].strip()))
            elif " " in line:
                raise ValueError("%s:%d: unknown directive: %s" % (rules_path, lineno, line))
            else:
                patterns.append(norm(line))
    return Scope(patterns, keeps)


def candidates(hl_root, scope):
    """Lower-case '/' paths (relative to valve/) of files that match the scope. Case-insensitive."""
    base = os.path.join(hl_root, "valve")
    found = set()
    for dirpath, _dirs, files in os.walk(base):
        for name in files:
            rel = norm(os.path.relpath(os.path.join(dirpath, name), base))
            if any(fnmatch.fnmatchcase(rel, pat) for pat in scope.patterns):
                found.add(rel)
    return found


# ---- reference sources -----------------------------------------------------

_LITERAL = re.compile(r'"([^"\\\n]*)"')


def code_refs(fork_dir):
    refs = Refs()
    for sub in ("server", "client", "game_shared"):
        for dirpath, _dirs, files in os.walk(os.path.join(fork_dir, sub)):
            for name in files:
                if not name.lower().endswith((".cpp", ".h", ".hpp", ".c")):
                    continue
                try:
                    with open(os.path.join(dirpath, name), encoding="latin-1") as f:
                        text = f.read()
                except OSError:
                    continue
                for m in _LITERAL.finditer(text):
                    lit = m.group(1)
                    if lit.lower().endswith(LITERAL_EXTS) and len(lit) > 4:
                        for path in expand_literal(lit):
                            refs.add(path, "code reference: " + lit)
    return refs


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


def model_events(path):
    """Event options (event 5004 sounds and any .mdl/.spr option) of an IDST model; [] for anything else."""
    try:
        with open(path, "rb") as f:
            data = f.read()
    except OSError:
        return []
    if len(data) < 168 or data[:4] != b"IDST":
        return []
    numseq, seqindex = struct.unpack_from("<ii", data, 160)
    out = []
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


def collect_models(base_dir):
    out = {}
    root = os.path.join(base_dir, "models")
    for dirpath, _dirs, files in os.walk(root):
        for name in files:
            if name.lower().endswith(".mdl"):
                full = os.path.join(dirpath, name)
                out[norm(os.path.relpath(full, base_dir))] = full
    return out


def classify(cands, refs, scope, hl_root, tf_dir=None):
    """Remove everything in cands that no reference keeps. A kept model keeps the sounds in its own events, and a model's
    'T' companion stays with it; both are iterated until nothing changes."""
    base = os.path.join(hl_root, "valve")
    valve_models = collect_models(base)
    tf_models = collect_models(tf_dir) if tf_dir else {}
    keep = {}
    for c in sorted(cands):
        if c in scope.keeps:
            keep[c] = "always keep (scope file)"
    changed = True
    local = Refs()
    local.update(refs)
    seen_models = set()
    while changed:
        changed = False
        for c in sorted(cands):
            if c in keep:
                continue
            reason = refs_match(local, c)
            if not reason and c.endswith("t.mdl") and c[:-5] + ".mdl" in keep:
                reason = "companion of " + c[:-5] + ".mdl"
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
            before = (len(local.exact), len(local.patterns))
            local.update(model_event_refs(new))
            if (len(local.exact), len(local.patterns)) != before:
                changed = True
    result = Result()
    for c in sorted(cands):
        if c in keep:
            result.keep.append((c, keep[c]))
        else:
            result.remove.append(c)
    return result


def refs_match(refs, cand):
    reason = refs.match(cand)
    if reason:
        return reason
    if cand.endswith(".wav") and cand.startswith("sound/"):
        return refs.match(cand[len("sound/"):])
    return None


def gather_refs(hl_root, tf_dir, fork, import_script):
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


def build_list(hl_root, tf_dir, fork, import_script, rules):
    scope = load_scope(rules)
    cands = candidates(hl_root, scope)
    refs = gather_refs(hl_root, tf_dir, fork, import_script)
    return classify(cands, refs, scope, hl_root, tf_dir)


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
    for rel in result.remove:
        size = os.path.getsize(os.path.join(base, rel))
        total += size
        lines.append("  remove %9d  valve/%s" % (size, rel))
    lines.append("")
    lines.append("In-scope files that stay, with the reason:")
    for rel, reason in result.keep:
        lines.append("  keep   valve/%s  (%s)" % (rel, reason))
    lines.append("")
    lines.append("%d files, %d bytes would be moved" % (len(result.remove), total))
    return "\n".join(lines) + "\n"


def confirm_token(text):
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


# ---- apply / restore -------------------------------------------------------

def inside(path, parent):
    a = os.path.normcase(os.path.abspath(path))
    b = os.path.normcase(os.path.abspath(parent))
    return a == b or a.startswith(b + os.sep)


def apply_moves(remove, hl_root, quarantine, manifest):
    """MOVE each file to <quarantine>/valve/<same relative path>. Never deletes. The manifest is written as it goes, so a
    failure part-way still leaves a manifest of what was moved."""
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
            m.write("%s\t%d\t%s\n" % (rel, size, digest))
            m.flush()
    return len(remove)


def read_manifest(manifest):
    hl_root = quarantine = None
    entries = []
    with open(manifest, encoding="utf-8") as f:
        for line in f:
            line = line.rstrip("\n")
            if line.startswith("# hl_root\t"):
                hl_root = line.split("\t", 1)[1]
            elif line.startswith("# quarantine\t"):
                quarantine = line.split("\t", 1)[1]
            elif line and not line.startswith("#"):
                rel, size, digest = line.split("\t")
                entries.append((rel, int(size), digest))
    if not hl_root or not quarantine:
        raise ValueError("manifest has no hl_root or quarantine header")
    return hl_root, quarantine, entries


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
    a = ap.parse_args(argv)

    if a.restore:
        try:
            n = restore_files(a.restore)
        except (OSError, ValueError) as e:
            print("restore failed: %s" % e, file=sys.stderr)
            return EXIT_FAILED
        print("restored %d files" % n)
        return 0

    for need in ("hl_root", "tf_dir", "fork", "import_script", "rules"):
        if not getattr(a, need):
            print("missing --%s" % need.replace("_", "-"), file=sys.stderr)
            return EXIT_USAGE
    if a.apply and a.quarantine and inside(a.quarantine, a.hl_root):
        print("the quarantine must not be inside the Half-Life install", file=sys.stderr)
        return EXIT_USAGE
    result = build_list(a.hl_root, a.tf_dir, a.fork, a.import_script, a.rules)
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
            n = apply_moves(result.remove, a.hl_root, a.quarantine, manifest)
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
