"""P15ck.3: install the dynamic-weather skies from the human's sky pack into a dev game folder.

Run as `python -I scripts\\assets\\tf_skies.py <command> ...` (nothing from the current folder is imported; the pack is untrusted data and is only read).
Standard library only. The committed manifest scripts\\assets\\tf-skies.tsv holds names and SHA-256 hashes, never an image.

  install  --manifest <tsv> --pack <dir> --dest <game dir> [--sevenzip <7z.exe>] [--unpack <scratch dir>]
  verify   --manifest <tsv> --pack <dir> [--sevenzip <7z.exe>] [--unpack <scratch dir>]     (hashes only, writes nothing outside the scratch folder)
  generate --pack <dir> --manifest <tsv> [--sevenzip <7z.exe>] [--unpack <scratch dir>]     (writes the manifest from SOURCES below; a maintainer command)

Manifest columns (tab separated, '#' lines are comments): slot, side, source, sha256.
  side is one of bk dn ft lf rt up (a face) or rar (an archive: hashed, then unpacked with 7-Zip).
  source is relative to the pack; a face inside an archive is "<archive>|<file in the archive>" (the file name is matched ignoring letter case).
A sky installs all six faces as gfx\\env\\tf_<slot><side>.tga (24-bit uncompressed TGA, bottom-left origin) or none; an existing file is never overwritten.

Exit codes: 0 ok, 1 usage, 5 a folder is missing, 6 a hash mismatch (that sky is skipped, the others continue), 7 a source file is missing (same), 8 the manifest is invalid.
"""
import argparse
import hashlib
import os
import struct
import subprocess
import sys

SIDES = ("bk", "dn", "ft", "lf", "rt", "up")
EXIT_OK, EXIT_USAGE, EXIT_FOLDER, EXIT_MISMATCH, EXIT_MISSING, EXIT_MANIFEST = 0, 1, 5, 6, 7, 8

# slot -> (source folder in the pack, file stem of the six faces); a hi-res slot is ("<archive path>", "mdtsky") and its faces are mdtskyBK.bmp ...
# The installed names are always tf_<slot>, which settles the "des" and "mdtsky" name clashes.
SOURCES = [
    ("tf_dawn1", "skies\\23", "morning"),
    ("tf_dawn2", "skies\\22", "morningdew_"),
    ("tf_dusk1", "skies\\16", "dusk"),
    ("tf_dusk2", "skies\\62", "desdusk"),
    ("tf_dusk3", "skies\\43", "sunset02"),
    ("tf_dusk4", "high resolution skies\\05\\05.rar", "mdtsky"),
    ("tf_night1", "skies\\25", "night"),
    ("tf_night2", "skies\\13", "dashnight256"),
    ("tf_night3", "skies\\60", "c2nite"),
    ("tf_storm1", "skies\\38", "nuclear_winter"),
    ("tf_overcast1", "high resolution skies\\07\\07.rar", "mdtsky"),
    ("tf_snow1", "skies\\58", "arcn"),
    ("tf_snow2", "skies\\50", "xt_cold"),
    ("tf_snow3", "high resolution skies\\01\\01.rar", "mdtsky"),
]


class SkyError(Exception):
    def __init__(self, code, text):
        Exception.__init__(self, text)
        self.code = code
        self.text = text


# ---------------------------------------------------------------- image readers (pure Python)

def read_tga(data):
    """-> (width, height, rows) rows top to bottom, each row bytes in B, G, R order."""
    if len(data) < 18:
        raise SkyError(EXIT_MANIFEST, "TGA too short")
    idlen, cmaptype, imgtype = data[0], data[1], data[2]
    cmaplen = struct.unpack_from("<H", data, 5)[0]
    cmapbits = data[7]
    width, height, bpp, desc = struct.unpack_from("<HHBB", data, 12)
    if imgtype not in (2, 10) or cmaptype != 0 or bpp not in (24, 32) or width == 0 or height == 0:
        raise SkyError(EXIT_MANIFEST, "unsupported TGA (type %d, %d bit)" % (imgtype, bpp))
    pos = 18 + idlen + (cmaplen * ((cmapbits + 7) // 8) if cmaptype else 0)
    px = bpp // 8
    count = width * height
    pixels = bytearray()
    if imgtype == 2:
        raw = data[pos:pos + count * px]
        if len(raw) < count * px:
            raise SkyError(EXIT_MANIFEST, "TGA pixel data too short")
        pixels = bytearray(raw)
    else:
        got = 0
        while got < count:
            if pos >= len(data):
                raise SkyError(EXIT_MANIFEST, "TGA RLE data too short")
            head = data[pos]
            pos += 1
            n = (head & 0x7F) + 1
            if head & 0x80:
                chunk = data[pos:pos + px]
                if len(chunk) < px:
                    raise SkyError(EXIT_MANIFEST, "TGA RLE data too short")
                pos += px
                pixels += chunk * n
            else:
                chunk = data[pos:pos + n * px]
                if len(chunk) < n * px:
                    raise SkyError(EXIT_MANIFEST, "TGA RLE data too short")
                pos += n * px
                pixels += chunk
            got += n
        pixels = pixels[:count * px]
    rows = []
    for y in range(height):
        row = bytes(pixels[y * width * px:(y + 1) * width * px])
        if px == 4:
            row = b"".join(row[i:i + 3] for i in range(0, len(row), 4))
        if desc & 0x10:  # right-to-left
            row = b"".join(row[i:i + 3] for i in range(len(row) - 3, -1, -3))
        rows.append(row)
    if not (desc & 0x20):  # bottom-left origin: the first stored row is the bottom one
        rows.reverse()
    return width, height, rows


def read_bmp(data):
    """24-bit uncompressed BMP -> (width, height, rows) like read_tga."""
    if len(data) < 54 or data[0:2] != b"BM":
        raise SkyError(EXIT_MANIFEST, "not a BMP")
    offset = struct.unpack_from("<I", data, 10)[0]
    width, height, planes, bpp, comp = struct.unpack_from("<iihhI", data, 18)
    if bpp != 24 or comp != 0 or width <= 0 or height == 0:
        raise SkyError(EXIT_MANIFEST, "unsupported BMP (%d bit, compression %d)" % (bpp, comp))
    topdown = height < 0
    height = abs(height)
    stride = (width * 3 + 3) & ~3
    rows = []
    for y in range(height):
        start = offset + y * stride
        row = data[start:start + width * 3]
        if len(row) < width * 3:
            raise SkyError(EXIT_MANIFEST, "BMP pixel data too short")
        rows.append(bytes(row))
    if not topdown:
        rows.reverse()
    return width, height, rows


def write_tga24(width, height, rows):
    """24-bit uncompressed TGA (type 2), bottom-left origin, from top-to-bottom rows."""
    head = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, width, height, 24, 0)
    return head + b"".join(reversed(rows))


def rot180(rows):
    return [b"".join(row[i:i + 3] for i in range(len(row) - 3, -1, -3)) for row in reversed(rows)]


def flip_vertical(rows):
    return list(reversed(rows))


def flip_horizontal(rows):
    return [b"".join(row[i:i + 3] for i in range(len(row) - 3, -1, -3)) for row in rows]


def fix_archive_face(side, rows):
    """The faces of the 1024 px archives are stored turned: the four side faces rotated by 180 degrees, up and down flipped horizontally
    (found by matching the edges of adjacent faces against a normal 256 px set; a face seen as is has the ground at the top of the picture).
    The up faces of these skies are not seamless with the side faces in any orientation: this one matches the left and right edges exactly."""
    return flip_horizontal(rows) if side in ("up", "dn") else rot180(rows)


def read_image(name, data):
    low = name.lower()
    if low.endswith(".tga"):
        return read_tga(data)
    if low.endswith(".bmp"):
        return read_bmp(data)
    raise SkyError(EXIT_MANIFEST, "unknown image type: " + name)


# ---------------------------------------------------------------- manifest

def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def load_manifest(path):
    """-> ordered dict slot -> {"rar": (source, sha) or None, "faces": {side: (source, sha)}}"""
    slots = {}
    try:
        with open(path, "r", encoding="utf-8") as f:
            lines = f.read().splitlines()
    except OSError as e:
        raise SkyError(EXIT_FOLDER, "manifest not readable: %s" % e)
    for n, line in enumerate(lines, 1):
        if not line.strip() or line.startswith("#"):
            continue
        cols = line.split("\t")
        if len(cols) != 4:
            raise SkyError(EXIT_MANIFEST, "manifest line %d: 4 tab separated columns expected" % n)
        slot, side, source, sha = cols
        if not slot.startswith("tf_") or (side not in SIDES and side != "rar") or len(sha) != 64:
            raise SkyError(EXIT_MANIFEST, "manifest line %d: bad slot, side or hash" % n)
        entry = slots.setdefault(slot, {"rar": None, "faces": {}})
        if side == "rar":
            entry["rar"] = (source, sha.lower())
        else:
            entry["faces"][side] = (source, sha.lower())
    for slot, entry in slots.items():
        if sorted(entry["faces"]) != sorted(SIDES):
            raise SkyError(EXIT_MANIFEST, "manifest: slot %s does not have all six faces" % slot)
    return slots


# ---------------------------------------------------------------- archives

def extract_archive(sevenzip, archive, outdir):
    os.makedirs(outdir, exist_ok=True)
    cmd = [sevenzip, "x", "-y", "-aoa", "-o" + outdir, archive]
    r = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, stdin=subprocess.DEVNULL, cwd=outdir)
    if r.returncode != 0:
        raise SkyError(EXIT_MISSING, "7-Zip could not unpack %s (exit %d)" % (archive, r.returncode))


def find_ci(folder, name):
    """A file of `folder` whose name equals `name` ignoring letter case, or None."""
    try:
        entries = os.listdir(folder)
    except OSError:
        return None
    for e in entries:
        if e.lower() == name.lower():
            return os.path.join(folder, e)
    return None


def resolve_face(pack, source, unpack_root, slot, extracted):
    """-> path of the source file (an archive member is looked up in the already extracted folder)."""
    if "|" in source:
        archive, member = source.split("|", 1)
        folder = extracted.get(archive)
        if folder is None:
            raise SkyError(EXIT_MISSING, "%s: archive %s was not unpacked" % (slot, archive))
        path = find_ci(folder, member)
    else:
        path = os.path.join(pack, source.replace("\\", os.sep))
        if not os.path.isfile(path):
            # an upper-case extension or a differently cased stem
            path = find_ci(os.path.dirname(path), os.path.basename(path))
    if path is None or not os.path.isfile(path):
        raise SkyError(EXIT_MISSING, "%s: source missing: %s" % (slot, source))
    return path


# ---------------------------------------------------------------- install / verify

def process_slot(slot, entry, pack, dest, sevenzip, unpack, write):
    """Returns a status word. Raises SkyError for a hash mismatch or a missing source (the slot is then skipped)."""
    targets = [os.path.join(dest, "gfx", "env", "%s%s.tga" % (slot, s)) for s in SIDES] if write else []
    if write and all(os.path.isfile(t) for t in targets):
        return "KEEP"
    extracted = {}
    rar = entry["rar"]
    if rar:
        if not sevenzip or not os.path.isfile(sevenzip):
            return "SKIP-no-7zip"
        rar_path = os.path.join(pack, rar[0].replace("\\", os.sep))
        if not os.path.isfile(rar_path):
            raise SkyError(EXIT_MISSING, "%s: archive missing: %s" % (slot, rar[0]))
        if sha256_file(rar_path) != rar[1]:
            raise SkyError(EXIT_MISMATCH, "%s: hash mismatch: %s" % (slot, rar[0]))
        folder = os.path.join(unpack, slot)
        extract_archive(sevenzip, rar_path, folder)
        extracted[rar[0]] = folder
    images = []
    for side in SIDES:
        source, sha = entry["faces"][side]
        path = resolve_face(pack, source, unpack, slot, extracted)
        if sha256_file(path) != sha:
            raise SkyError(EXIT_MISMATCH, "%s: hash mismatch: %s" % (slot, source))
        if write:
            with open(path, "rb") as f:
                w, h, rows = read_image(path, f.read())
            if "|" in source:
                rows = fix_archive_face(side, rows)
            images.append((w, h, rows))
    if not write:
        return "OK"
    sizes = set((w, h) for w, h, _ in images)
    if len(sizes) != 1 or images[0][0] != images[0][1]:
        raise SkyError(EXIT_MANIFEST, "%s: the six faces are not one square size" % slot)
    os.makedirs(os.path.join(dest, "gfx", "env"), exist_ok=True)
    # all or nothing: write every missing target under a temporary name first, then rename (a rename never replaces a file on Windows)
    temps = []
    try:
        for target, (w, h, rows) in zip(targets, images):
            if os.path.exists(target):
                continue  # never overwrite
            tmp = target + ".tmp"
            with open(tmp, "wb") as f:
                f.write(write_tga24(w, h, rows))
            temps.append((tmp, target))
        for tmp, target in temps:
            os.rename(tmp, target)
    except BaseException:
        for tmp, target in temps:
            try:
                os.remove(tmp)
            except OSError:
                pass
        raise
    return "INSTALLED %dx%d" % images[0][:2]


def run(command, manifest, pack, dest, sevenzip, unpack):
    slots = load_manifest(manifest)
    if not os.path.isdir(pack):
        print("sky pack folder is missing: %s" % pack)
        return EXIT_FOLDER
    if command == "install" and not os.path.isdir(dest):
        print("game folder is missing: %s" % dest)
        return EXIT_FOLDER
    counts = {"INSTALLED": 0, "KEEP": 0, "SKIP": 0, "OK": 0, "FAIL": 0}
    missing = mismatch = False
    for slot, entry in slots.items():
        try:
            status = process_slot(slot, entry, pack, dest, sevenzip, unpack, command == "install")
        except SkyError as e:
            print("FAIL %s" % e.text)
            counts["FAIL"] += 1
            if e.code == EXIT_MISMATCH:
                mismatch = True
            else:
                missing = True
            continue
        word = status.split(" ")[0]
        if word == "SKIP-no-7zip":
            print("SKIP %s no-7zip (the 1024 px skies need 7-Zip: set TF_7ZIP)" % slot)
            counts["SKIP"] += 1
        else:
            print("%s %s" % (status, slot))
            counts[word] += 1
    code = EXIT_MISSING if missing else EXIT_MISMATCH if mismatch else EXIT_OK
    print("skies: %d installed, %d kept, %d skipped, %d verified, %d failed" % (counts["INSTALLED"], counts["KEEP"], counts["SKIP"], counts["OK"], counts["FAIL"]))
    return code


def generate(pack, manifest, sevenzip, unpack):
    rows = ["# P15ck.3 manifest of the dynamic-weather skies: names and SHA-256 only, no image data.",
            "# columns: slot<TAB>side<TAB>source (relative to the pack; archive|member for a face inside a .rar)<TAB>sha256   (side rar = the archive itself)",
            "# generator: python -I scripts\\assets\\tf_skies.py generate --pack <dir> --manifest scripts\\assets\\tf-skies.tsv"]
    for slot, folder, stem in SOURCES:
        if folder.endswith(".rar"):
            if not sevenzip or not os.path.isfile(sevenzip):
                raise SkyError(EXIT_MISSING, "7-Zip is needed for " + slot)
            rar_path = os.path.join(pack, folder.replace("\\", os.sep))
            out = os.path.join(unpack, slot)
            extract_archive(sevenzip, rar_path, out)
            rows.append("\t".join([slot, "rar", folder, sha256_file(rar_path)]))
            for side in SIDES:
                path = find_ci(out, "%s%s.bmp" % (stem, side))
                if path is None:
                    raise SkyError(EXIT_MISSING, "%s: %s%s.bmp not in the archive" % (slot, stem, side))
                rows.append("\t".join([slot, side, "%s|%s" % (folder, os.path.basename(path)), sha256_file(path)]))
        else:
            for side in SIDES:
                rel = "%s\\%s%s.tga" % (folder, stem, side)
                path = os.path.join(pack, rel.replace("\\", os.sep))
                if not os.path.isfile(path):
                    path = find_ci(os.path.dirname(path), os.path.basename(path))
                if path is None:
                    raise SkyError(EXIT_MISSING, "%s: %s missing" % (slot, rel))
                rows.append("\t".join([slot, side, "%s\\%s" % (folder, os.path.basename(path)), sha256_file(path)]))
    with open(manifest, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(rows) + "\n")
    print("wrote %d rows to %s" % (len(rows), manifest))
    return EXIT_OK


def main(argv):
    p = argparse.ArgumentParser(prog="tf_skies.py", description="P15ck.3 sky import")
    p.add_argument("command", choices=("install", "verify", "generate"))
    p.add_argument("--manifest", required=True)
    p.add_argument("--pack", required=True)
    p.add_argument("--dest")
    p.add_argument("--sevenzip", default="")
    p.add_argument("--unpack", default="")
    try:
        a = p.parse_args(argv)
    except SystemExit:
        return EXIT_USAGE
    if a.command == "install" and not a.dest:
        print("install needs --dest")
        return EXIT_USAGE
    unpack = a.unpack or os.path.join(os.getcwd(), ".tools", "skies-unpack")
    try:
        if a.command == "generate":
            return generate(a.pack, a.manifest, a.sevenzip, unpack)
        return run(a.command, a.manifest, a.pack, a.dest, a.sevenzip, unpack)
    except SkyError as e:
        print(e.text)
        return e.code


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
