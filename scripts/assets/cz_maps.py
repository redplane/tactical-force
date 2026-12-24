"""P15by.1: install the Condition Zero maps that SyPB has a waypoint for. Standard library only, run with `python -I`.

The committed manifest (scripts/assets/cz-maps.tsv) holds names and SHA-256 values only, never content. Each map is a unit
(its .bsp, its .pwf, every resource it needs that the CZ cstrike folder holds), installed ALL-OR-NOTHING and never over an
existing file. Files that another block of import-dev-assets.bat installs are `dep` rows (checked, never copied); files the map
names that this install does not hold are `gap` rows (recorded, never filled).

CLI:
  cz_maps.py generate --cz <cstrike> --hl-root <HL root> --quarantine <dir> --import-script <bat> --sypb-tree <tree.json | -> \\
                      --sypb-commit <sha> --waypoints <dir> --installed <game dir> --out <tsv>
  cz_maps.py fetch    --manifest <tsv> --dest <dir>
  cz_maps.py install  --manifest <tsv> --cz <cstrike> --waypoints <dir> --dest <game dir>
  cz_maps.py check    --manifest <tsv>
Exit: 0 ok; 1 usage; 5 a root folder missing; 6 a hash mismatch (map skipped); 7 a source missing (map skipped);
8 manifest invalid; 9 generation refused (malformed BSP / WAD / MDL, unresolved texture, unsafe path, two hashes for one path).
`install` never uses the network; `fetch` is the only command that does (pinned commit, SHA-256 checked).
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import shutil
import struct
import sys
import urllib.request
from dataclasses import dataclass, field

EXIT_OK, EXIT_USAGE, EXIT_ROOT, EXIT_MISMATCH, EXIT_MISSING, EXIT_MANIFEST, EXIT_GENERATE = 0, 1, 5, 6, 7, 8, 9
KINDS = ("file", "pwf", "dep", "gap")
GAP_KINDS = ("quarantine", "missing")
SYPB_REPO = "CCNHsK-Dev/SyPB_Waypoint"
SKY_SIDES = ("up", "dn", "lf", "rt", "ft", "bk")
HEX64 = re.compile(r"^[0-9a-f]{64}$")
FETCH_HINT = "python -I scripts\\assets\\cz_maps.py fetch --manifest scripts\\assets\\cz-maps.tsv --dest <TF_SYPB_WAYPOINT_DIR>"


@dataclass
class Row:
    map: str
    kind: str
    path: str
    sha256: str


@dataclass
class InstallResult:
    installed_maps: list = field(default_factory=list)
    skipped: dict = field(default_factory=dict)
    copied: int = 0
    present: int = 0
    kept: list = field(default_factory=list)
    dep_missing: list = field(default_factory=list)
    gaps: int = 0
    missing: bool = False
    mismatch: bool = False
    deps: int = 0


# ---- bounded readers --------------------------------------------------------

def _need(data, ofs, length, what):
    if ofs < 0 or length < 0 or ofs + length > len(data):
        raise ValueError("%s: offset %d length %d outside the file (%d bytes)" % (what, ofs, length, len(data)))


def _lump(bsp, index):
    _need(bsp, 0, 4 + 8 * 15, "BSP header")
    if struct.unpack_from("<i", bsp, 0)[0] != 30:
        raise ValueError("not a BSP version 30 file")
    ofs, length = struct.unpack_from("<ii", bsp, 4 + 8 * index)
    _need(bsp, ofs, length, "BSP lump %d" % index)
    return ofs, length


_KV = re.compile(r'"([^"]*)"\s+"([^"]*)"')


def read_entities(bsp_bytes):
    ofs, length = _lump(bsp_bytes, 0)
    text = bsp_bytes[ofs:ofs + length].split(b"\0", 1)[0].decode("latin-1")
    ents = []
    for block in re.findall(r"\{([^}]*)\}", text):
        ents.append({k.lower(): v for k, v in _KV.findall(block)})
    return ents


def external_textures(bsp_bytes):
    ofs, length = _lump(bsp_bytes, 2)
    if length == 0:
        return []
    _need(bsp_bytes, ofs, 4, "texture lump")
    n = struct.unpack_from("<i", bsp_bytes, ofs)[0]
    if n < 0 or n > 4096:
        raise ValueError("texture count %d" % n)
    _need(bsp_bytes, ofs, 4 + 4 * n, "texture offsets")
    out = []
    for i in range(n):
        o = struct.unpack_from("<i", bsp_bytes, ofs + 4 + 4 * i)[0]
        if o < 0:
            continue
        _need(bsp_bytes, ofs + o, 40, "miptex %d" % i)
        name = bsp_bytes[ofs + o:ofs + o + 16].split(b"\0")[0].decode("latin-1").lower()
        if struct.unpack_from("<I", bsp_bytes, ofs + o + 24)[0] == 0:
            out.append(name)
    return out


def wad_names(wad_bytes):
    if wad_bytes[:4] not in (b"WAD3", b"WAD2"):
        return set()
    _need(wad_bytes, 0, 12, "WAD header")
    n, ofs = struct.unpack_from("<ii", wad_bytes, 4)
    if n < 0 or n > 65536:
        raise ValueError("WAD entry count %d" % n)
    _need(wad_bytes, ofs, 32 * n, "WAD directory")
    return {wad_bytes[ofs + i * 32 + 16:ofs + i * 32 + 32].split(b"\0")[0].decode("latin-1").lower() for i in range(n)}


def _norm_res(value):
    v = value.strip().replace("\\", "/").lstrip("/")
    return v


def entity_resources(ents):
    """Normalised model / sprite / sound paths the entities name (original case; sounds get the sound/ prefix)."""
    seen = {}
    for ent in ents:
        for value in ent.values():
            v = _norm_res(value)
            low = v.lower()
            if not v or v[0] in "!*":
                continue
            if low.endswith((".mdl", ".spr")):
                path = v
            elif low.endswith(".wav"):
                path = v if low.startswith("sound/") else "sound/" + v
            else:
                continue
            seen.setdefault(path.lower(), path)
    return set(seen.values())


def studio_companions(mdl_bytes, rel):
    """The files the engine appends: <name>T.mdl when the model has no textures, <name>NN.mdl for each extra sequence group."""
    if mdl_bytes[:4] != b"IDST" or len(mdl_bytes) < 184:
        return []
    numseqgroups = struct.unpack_from("<i", mdl_bytes, 172)[0]
    numtextures = struct.unpack_from("<i", mdl_bytes, 180)[0]
    base = rel[:-4]
    out = []
    if numtextures == 0:
        out.append(base + "T.mdl")
    for i in range(1, max(numseqgroups, 0)):
        out.append(base + "%02d.mdl" % i)
    return out


def check_pwf(pwf_bytes, map_name):
    if len(pwf_bytes) < 80:
        raise ValueError("waypoint file too short")
    if pwf_bytes[:8].split(b"\0")[0] != b"PODWAY!":
        raise ValueError("bad magic")
    version, count = struct.unpack_from("<ii", pwf_bytes, 8)
    if version != 7:
        raise ValueError("bad version %d" % version)
    if count <= 0:
        raise ValueError("node count is zero")
    if count > 1024:
        raise ValueError("node count %d over 1024" % count)
    if len(pwf_bytes) != 80 + 204 * count:
        raise ValueError("size %d does not match %d nodes" % (len(pwf_bytes), count))
    name = pwf_bytes[16:48].split(b"\0")[0].decode("latin-1")
    if name.lower() != map_name.lower():
        raise ValueError("header map name %r is not %r" % (name, map_name))
    return count


# ---- selection and manifest ------------------------------------------------

def select_maps(cz_maps, sypb_paths, pinned_maps):
    have = set()
    for p in sypb_paths:
        q = p.replace("\\", "/")
        if q.lower().startswith("waypoints/") and q.lower().endswith(".pwf"):
            have.add(q[len("waypoints/"):-4].lower())
    pinned = {m.lower() for m in pinned_maps}
    return sorted({m.lower() for m in cz_maps if m.lower() in have and m.lower() not in pinned})


_PINNED_LINE = re.compile(r'^\s*call\s+:(row|repair|convert)\s+("[^"]*"|\S+)\s+"([^"]*)"(.*)$', re.I)
_HASH_IN = re.compile(r"\b([0-9a-fA-F]{64})\b")


def pinned_rows(text):
    """destination (lower case, '/') -> final SHA-256 of the :row / :repair / :convert lines of import-dev-assets.bat."""
    out = {}
    for line in text.splitlines():
        m = _PINNED_LINE.match(line)
        if not m:
            continue
        hashes = _HASH_IN.findall(m.group(4))
        out[m.group(3).replace("\\", "/").lower()] = hashes[-1].lower() if hashes else ""
    return out


def pinned_destinations(import_script_text):
    return set(pinned_rows(import_script_text))


_ROOTS = ("maps/", "gfx/env/", "models/", "sprites/", "sound/")


def safe_dest(rel):
    if not rel or "\\" in rel or ":" in rel or rel.startswith("/") or rel.startswith("~"):
        return False
    parts = rel.split("/")
    if any(p in ("", ".", "..") for p in parts):
        return False
    low = rel.lower()
    if len(parts) == 1:
        return low.endswith(".wad")
    return low.startswith(_ROOTS)


def write_manifest(rows, header, path):
    lines = ["# P15by.1 manifest of the Condition Zero maps with a SyPB waypoint: names and SHA-256 only, no content.",
             "# columns: map<TAB>kind<TAB>path<TAB>sha256   (kind: file = copied from the CZ cstrike folder, pwf = copied from the waypoint folder,",
             "#          dep = installed by another block of import-dev-assets.bat (checked, never copied), gap = named by the map, not installed)"]
    for k, v in header.items():
        lines.append("# %s %s" % (k, v))
    for r in rows:
        lines.append("%s\t%s\t%s\t%s" % (r.map, r.kind, r.path, r.sha256))
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")


def read_manifest(path):
    header, rows, by_path = {}, [], {}
    with open(path, encoding="utf-8") as f:
        for n, raw in enumerate(f, 1):
            line = raw.rstrip("\r\n")
            if not line.strip():
                continue
            if line.startswith("#"):
                words = line[1:].strip().split(None, 1)
                if len(words) == 2 and words[0] in ("generator", "sypb_repo", "sypb_commit", "source"):
                    header[words[0]] = words[1]
                continue
            cols = line.split("\t")
            if len(cols) != 4:
                raise ValueError("%s:%d: expected 4 columns" % (path, n))
            m, kind, rel, sha = cols
            if not m or m != m.lower() or not re.match(r"^[a-z0-9_$]+$", m):
                raise ValueError("%s:%d: bad map name %r" % (path, n, m))
            if kind not in KINDS:
                raise ValueError("%s:%d: unknown kind %r" % (path, n, kind))
            if not safe_dest(rel):
                raise ValueError("%s:%d: unsafe path %r" % (path, n, rel))
            if kind == "gap":
                if sha not in GAP_KINDS:
                    raise ValueError("%s:%d: gap needs quarantine or missing" % (path, n))
            elif not HEX64.match(sha):
                raise ValueError("%s:%d: bad SHA-256" % (path, n))
            if kind != "gap":
                key = rel.lower()
                if by_path.setdefault(key, sha) != sha:
                    raise ValueError("%s:%d: two hashes for %s" % (path, n, rel))
            rows.append(Row(m, kind, rel, sha))
    return header, rows


# ---- helpers ----------------------------------------------------------------

def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def find_ci(root, rel):
    """The real-case relative path of rel under root (case-insensitive), or None."""
    cur = root
    out = []
    for part in rel.replace("\\", "/").split("/"):
        try:
            names = os.listdir(cur)
        except OSError:
            return None
        hit = part if part in names else next((n for n in names if n.lower() == part.lower()), None)
        if hit is None:
            return None
        out.append(hit)
        cur = os.path.join(cur, hit)
    return "/".join(out)


def _inside(path, parent):
    a = os.path.normcase(os.path.abspath(path))
    b = os.path.normcase(os.path.abspath(parent))
    return a == b or a.startswith(b + os.sep)


# ---- install ---------------------------------------------------------------

def install(rows, cz_dir, waypoint_dir, dest_dir, out=print):
    res = InstallResult()
    by_map = {}
    for r in rows:
        by_map.setdefault(r.map, []).append(r)
    for r in rows:
        if r.kind != "gap" and not _inside(os.path.join(dest_dir, r.path), dest_dir):
            raise ValueError("path leaves the destination: %s" % r.path)
    hashes = {}
    done = {}          # destination (lower) -> outcome, so a shared file is counted once

    def src_of(r):
        if r.kind == "pwf":
            real = find_ci(waypoint_dir, os.path.basename(r.path)) if os.path.isdir(waypoint_dir) else None
            return os.path.join(waypoint_dir, real) if real else None
        real = find_ci(cz_dir, r.path) if os.path.isdir(cz_dir) else None
        return os.path.join(cz_dir, real) if real else None

    def digest(p):
        if p not in hashes:
            hashes[p] = sha256_file(p)
        return hashes[p]

    for m, mrows in by_map.items():
        reason = None
        for r in mrows:
            if r.kind not in ("file", "pwf"):
                continue
            src = src_of(r)
            if src is None:
                reason = "source missing: %s" % r.path
                if r.kind == "pwf":
                    reason += " (download the pinned waypoints with: %s)" % FETCH_HINT
                res.missing = True
                break
            if digest(src) != r.sha256:
                reason = "hash mismatch: %s" % r.path
                res.mismatch = True
                break
        if reason:
            res.skipped[m] = reason
            out("CZ map %s skipped: %s" % (m, reason))
            continue
        copied = present = gaps = 0
        for r in mrows:
            if r.kind == "gap":
                gaps += 1
                continue
            dest = os.path.join(dest_dir, r.path)
            if r.kind == "dep":
                res.deps += 1
                if not os.path.exists(dest):
                    res.dep_missing.append("%s: %s" % (m, r.path))
                    out("CZ map %s: dependency not installed by another block: %s" % (m, r.path))
                continue
            key = r.path.lower()
            if key in done:
                if done[key] == "present":
                    present += 1
                continue
            if os.path.exists(dest):
                if sha256_file(dest) == r.sha256:
                    done[key] = "present"
                    present += 1
                    res.present += 1
                else:
                    done[key] = "kept"
                    res.kept.append(r.path)
                    out("CZ map %s: kept the existing file, different content: %s" % (m, r.path))
                continue
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            shutil.copyfile(src_of(r), dest)
            done[key] = "copied"
            copied += 1
            res.copied += 1
        res.gaps += gaps
        res.installed_maps.append(m)
        out("CZ map %s: installed (%d copied, %d present, %d gaps)" % (m, copied, present, gaps))
    out("CZ maps: %d of %d installed, %d files copied, %d kept, %d dependencies, %d gaps (see scripts\\assets\\cz-maps.tsv)"
        % (len(res.installed_maps), len(by_map), res.copied, len(res.kept), res.deps, res.gaps))
    return res


# ---- fetch -------------------------------------------------------------------

# A waypoint file the project edits (plans/.../italy-balcony-waypoints): the manifest pins the EDITED file; `fetch` downloads the SyPB original (checked against its own hash) and runs the
# edit script (scripts/assets/<script>.py: patch(bytes) -> bytes) on it, then checks the manifest hash.
PATCHED_PWF = {"cs_italy_cz.pwf": ("2916c9607a1a55c777c6a0bdc2d331719ed57e457e77230acea61f2f074f35ae", "italycz_balcony")}


def load_patch(script):
    import importlib.util
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), script + ".py")
    spec = importlib.util.spec_from_file_location(script, path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod.patch


def fetch(rows, dest_dir, commit, opener=urllib.request.urlopen, out=print):
    """Download exactly the manifest's .pwf files at the pinned commit; returns the number of failures."""
    os.makedirs(dest_dir, exist_ok=True)
    failures = 0
    for r in rows:
        if r.kind != "pwf":
            continue
        name = os.path.basename(r.path)
        target = os.path.join(dest_dir, name)
        if os.path.isfile(target) and sha256_file(target) == r.sha256:
            continue
        url = "https://raw.githubusercontent.com/%s/%s/Waypoints/%s" % (SYPB_REPO, commit, name)
        try:
            with opener(url) as resp:
                body = resp.read()
        except OSError as e:
            out("fetch failed: %s (%s)" % (url, e))
            failures += 1
            continue
        if name in PATCHED_PWF:
            orig_sha, script = PATCHED_PWF[name]
            if hashlib.sha256(body).hexdigest() != orig_sha:
                out("fetch hash mismatch (the SyPB original), not saved: %s" % name)
                failures += 1
                continue
            body = load_patch(script)(body)
        if hashlib.sha256(body).hexdigest() != r.sha256:
            out("fetch hash mismatch, not saved: %s" % name)
            failures += 1
            continue
        with open(target, "wb") as f:
            f.write(body)
    return failures


# ---- generate ----------------------------------------------------------------

class Generator:
    def __init__(self, cz, hl_valve, quarantine, pinned, installed, waypoints):
        self.cz, self.hl, self.quar, self.pinned, self.installed, self.waypoints = cz, hl_valve, quarantine, pinned, installed, waypoints
        self.sha = {}
        self.wad_cache = {}

    def cz_file(self, rel):
        real = find_ci(self.cz, rel)
        return (real, os.path.join(self.cz, real)) if real else (None, None)

    def hash_cz(self, full):
        if full not in self.sha:
            self.sha[full] = sha256_file(full)
        return self.sha[full]

    def wad_contents(self, tag, name):
        key = (tag, name.lower())
        if key not in self.wad_cache:
            root = {"tf": self.installed, "hl": self.hl, "cz": self.cz}[tag]
            real = find_ci(root, name) if root else None
            names = None
            if real:
                with open(os.path.join(root, real), "rb") as f:
                    names = wad_names(f.read())
            self.wad_cache[key] = (real, names)
        return self.wad_cache[key]

    def resource(self, m, rel, rows, kind_hint="res"):
        """Classify one resource path of map m into rows."""
        low = rel.lower()
        if low in self.pinned:
            rows.append(Row(m, "dep", low, self.pinned[low]))
            return
        if find_ci(self.hl, rel):
            return                                   # the Half-Life base folder holds it
        if self.quar and find_ci(os.path.join(self.quar, "valve"), rel):
            rows.append(Row(m, "gap", rel, "quarantine"))
            return
        real, full = self.cz_file(rel)
        if real is None:
            rows.append(Row(m, "gap", rel, "missing"))
            return
        rows.append(Row(m, "file", real, self.hash_cz(full)))
        if real.lower().endswith(".mdl"):
            with open(full, "rb") as f:
                comps = studio_companions(f.read(), real)
            for c in comps:
                creal, cfull = self.cz_file(c)
                if creal is None:
                    rows.append(Row(m, "gap", c, "missing"))
                else:
                    rows.append(Row(m, "file", creal, self.hash_cz(cfull)))

    def unit(self, m):
        bsp_real, bsp_full = self.cz_file("maps/%s.bsp" % m)
        with open(bsp_full, "rb") as f:
            bsp = f.read()
        ents = read_entities(bsp)
        world = next((e for e in ents if e.get("classname") == "worldspawn"), {})
        rows = [Row(m, "file", bsp_real if bsp_real.startswith("maps/") else "maps/" + bsp_real, self.hash_cz(bsp_full))]
        pwf_path = os.path.join(self.waypoints, m + ".pwf")
        if not os.path.isfile(pwf_path):
            raise ValueError("%s: waypoint file missing in %s" % (m, self.waypoints))
        with open(pwf_path, "rb") as f:
            pwf = f.read()
        check_pwf(pwf, m)
        rows.append(Row(m, "pwf", "maps/%s.pwf" % m, hashlib.sha256(pwf).hexdigest()))
        # textures: first wad of the map's wad key (engine order) that holds the name; tf (installed), then the HL base, then CZ
        wadkey = [w.replace("\\", "/").split("/")[-1].strip() for w in world.get("wad", "").split(";") if w.strip()]
        needed = {}
        unresolved = []
        for tex in external_textures(bsp):
            found = None
            for w in wadkey:
                for tag in ("tf", "hl", "cz"):
                    real, names = self.wad_contents(tag, w)
                    if names and tex in names:
                        found = (w, tag, real)
                        break
                if found:
                    break
            if found is None:
                unresolved.append(tex)
            else:
                needed[found[0].lower()] = found
        if unresolved:
            raise ValueError("%s: unresolved textures %s (wad key %s)" % (m, unresolved[:5], wadkey))
        for _w, (w, tag, real) in sorted(needed.items()):
            if tag == "tf":
                rows.append(Row(m, "dep", real.lower(), self.pinned.get(real.lower(), "")))
            elif tag == "cz":
                rows.append(Row(m, "file", real, self.hash_cz(os.path.join(self.cz, real))))
        # sky
        sky = world.get("skyname", "").strip()
        if sky:
            for side in SKY_SIDES:
                self.resource(m, "gfx/env/%s%s.tga" % (sky, side), rows)
        for rel in sorted(entity_resources(ents), key=str.lower):
            self.resource(m, rel, rows)
        return rows


def generate(cz, hl_root, quarantine, import_script, sypb_paths, commit, waypoints, installed, out_path, out=print):
    with open(import_script, encoding="latin-1") as f:
        pinned = pinned_rows(f.read())
    pinned_maps = {p[len("maps/"):-4] for p in pinned if p.startswith("maps/") and p.endswith(".bsp")}
    cz_maps = [n[:-4] for n in os.listdir(os.path.join(cz, "maps")) if n.lower().endswith(".bsp")]
    chosen = select_maps(cz_maps, sypb_paths, pinned_maps)
    gen = Generator(cz, os.path.join(hl_root, "valve"), quarantine, pinned, installed, waypoints)
    rows = []
    for m in chosen:
        if "Waypoints/%s.pwf" % m not in sypb_paths:
            raise ValueError("%s: the waypoint in the SyPB tree is not spelled Waypoints/%s.pwf" % (m, m))
        rows.extend(gen.unit(m))
    order = {"file": 0, "pwf": 1, "dep": 2, "gap": 3}
    seen, uniq = set(), []
    for r in sorted(rows, key=lambda r: (r.map, order[r.kind], r.path.lower())):
        k = (r.map, r.kind, r.path.lower())
        if k not in seen:
            seen.add(k)
            uniq.append(r)
    header = {"generator": "scripts/assets/cz_maps.py generate", "sypb_repo": SYPB_REPO, "sypb_commit": commit,
              "source": "TF_CZ_ROOT\\cstrike"}
    write_manifest(uniq, header, out_path)
    read_manifest(out_path)     # the written file must pass the reader
    out("generated %d rows for %d maps: %s" % (len(uniq), len(chosen), out_path))
    return chosen


def _paths_from_tree(path):
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
    items = data["tree"] if isinstance(data, dict) else data
    return [i["path"] if isinstance(i, dict) else i for i in items]


# ---- CLI -------------------------------------------------------------------

def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd")
    g = sub.add_parser("generate")
    for opt in ("cz", "hl-root", "quarantine", "import-script", "sypb-tree", "sypb-commit", "waypoints", "installed", "out"):
        g.add_argument("--" + opt, required=True)
    f = sub.add_parser("fetch")
    f.add_argument("--manifest", required=True)
    f.add_argument("--dest", required=True)
    i = sub.add_parser("install")
    for opt in ("manifest", "cz", "waypoints", "dest"):
        i.add_argument("--" + opt, required=True)
    c = sub.add_parser("check")
    c.add_argument("--manifest", required=True)
    try:
        a = ap.parse_args(argv)
    except SystemExit:
        return EXIT_USAGE
    if not a.cmd:
        ap.print_usage(sys.stderr)
        return EXIT_USAGE

    if a.cmd == "generate":
        for d in (a.cz, a.hl_root, a.waypoints):
            if not os.path.isdir(d):
                print("folder missing: %s" % d, file=sys.stderr)
                return EXIT_ROOT
        try:
            if a.sypb_tree == "-":
                paths = ["Waypoints/" + n for n in os.listdir(a.waypoints) if n.lower().endswith(".pwf")]
            else:
                paths = _paths_from_tree(a.sypb_tree)
            generate(a.cz, a.hl_root, a.quarantine, a.import_script, paths, a.sypb_commit, a.waypoints, a.installed, a.out)
        except (ValueError, OSError, KeyError) as e:
            print("generation refused: %s" % e, file=sys.stderr)
            return EXIT_GENERATE
        return EXIT_OK

    try:
        header, rows = read_manifest(a.manifest)
    except (ValueError, OSError) as e:
        print("manifest invalid: %s" % e, file=sys.stderr)
        return EXIT_MANIFEST
    if a.cmd == "check":
        print("manifest ok: %d rows, %d maps" % (len(rows), len({r.map for r in rows})))
        return EXIT_OK
    if a.cmd == "fetch":
        n = fetch(rows, a.dest, header.get("sypb_commit", ""))
        return EXIT_MISSING if n else EXIT_OK
    if not os.path.isdir(a.dest):
        print("destination missing: %s" % a.dest, file=sys.stderr)
        return EXIT_ROOT
    if not os.path.isdir(a.cz):
        print("CZ cstrike folder missing: %s (every CZ map skipped)" % a.cz, file=sys.stderr)
        return EXIT_ROOT
    try:
        res = install(rows, a.cz, a.waypoints, a.dest)
    except ValueError as e:
        print("manifest invalid: %s" % e, file=sys.stderr)
        return EXIT_MANIFEST
    if res.mismatch:
        return EXIT_MISMATCH
    if res.missing:
        return EXIT_MISSING
    return EXIT_OK


if __name__ == "__main__":
    sys.exit(main())
