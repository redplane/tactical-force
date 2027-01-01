"""
p15db4_mount_bones.py - Tactical Force P15db.4: gives three gun models the `scope_mount` bone the ACOG is drawn on.

The human's skins folder is READ-ONLY for us (human 2027-01-02): this script only READS it, copies the sources it needs into a work folder
(default <repo>/.tools/p15db4-models, git-ignored), adds the bone THERE, compiles with pxstudiomdl and leaves the finished .mdl files in the work
folder; scripts/import-dev-assets.bat installs them from there. Nothing third-party is committed.

  galil/v_galil.mdl, galil/p_galil.mdl : the build_galil sources (REF.smd, Hands.smd, p_galil_ref.smd and every animation .smd): one node
        "scope_mount" (a child of "Gun") is appended to every nodes list and one line to every skeleton frame, and one `$attachment` naming the
        bone is appended to each QC after the last existing one (the compiler keeps a bone an attachment names; every existing attachment keeps its
        index, so the muzzle, the shell ejection and the P15bu.1 $keyvalues view block are unchanged).
  mp-7/p_mp-7.mdl : the installed p_ MP7 (models/weapons/mp-7/p_mp-7.mdl, the asset code is mp-7) is a finished GoldSrc model with no source: the bone is inserted into the compiled file (one more bone at
        the end of the bone array, one more empty animation at the end of every animation array, every later offset of the file moved).
        No other bone, vertex, sequence or attachment changes.

usage: p15db4_mount_bones.py --skins <TF_SKINS_DIR> --work <work folder> --pxstudiomdl <exe> --mp7 <installed models/weapons/mp-7/p_mp-7.mdl>
The place of the bone is only a rough rail position: the weapon data file's fit row is tuned by eye over it.
"""
import argparse
import os
import re
import shutil
import struct
import subprocess
import sys

BONE = "scope_mount"
CR = chr(13)
LF = chr(10)
GALIL_FILES = ["ACE23.bmp", "Hands.smd", "REF.smd", "p_galil_ref.smd", "sleeve_diffuse.bmp", "v_hands.bmp", "v_galil.qc", "p_galil.qc"]
GALIL_DIRS = ["v_galil_anims", "p_galil_anims"]
GALIL_BONE = dict(parent="Gun", pos=(6.0, 0.0, 3.2), p_pos=(6.0, 0.0, 4.4))
# the p_ MP7 mesh hangs on its "Line01" bone (barrel +x, up +y, width z): the bone sits on the rail top and is turned so that its +z is up, as on the other guns
MP7_BONE = dict(parent="Line01", pos=(0.5, 2.0, 0.75), rot=(-1.5708, 0.0, 0.0))


def eol_of(text):
    return CR + LF if CR + LF in text else LF


def add_bone_smd(path, parent_name, pos):
    """Append the bone to the nodes list and to every skeleton frame of one SMD. Returns True when the file changed."""
    text = open(path, "r", newline="").read()
    eol = eol_of(text)
    lines = text.split(eol)
    out = []
    section = None
    nodes = {}
    newidx = None
    frame_open = False
    fmt = "%d %.6f %.6f %.6f 0.000000 0.000000 0.000000"
    for raw in lines:
        s = raw.strip()
        if s == "nodes":
            section = "nodes"
        elif s == "skeleton":
            section = "skeleton"
            frame_open = False
        elif s == "triangles":
            section = "triangles"
        elif s == "end":
            if section == "nodes":
                if BONE in nodes:
                    return False
                newidx = max(nodes.values()) + 1
                parent = next(v for k, v in nodes.items() if k.lower() == parent_name.lower())
                out.append('%d "%s" %d' % (newidx, BONE, parent))
            elif section == "skeleton":
                if frame_open:
                    out.append(fmt % (newidx, pos[0], pos[1], pos[2]))
                frame_open = False
            section = None
        elif section == "nodes":
            m = re.match(r'\s*(\d+)\s+"([^"]+)"\s+(-?\d+)', raw)
            if m:
                nodes[m.group(2)] = int(m.group(1))
        elif section == "skeleton" and s.startswith("time"):
            if frame_open:
                out.append(fmt % (newidx, pos[0], pos[1], pos[2]))
            frame_open = True
        out.append(raw)
    open(path, "w", newline="").write(eol.join(out))
    return True


def add_attachment_qc(path):
    """Append `$attachment <next index> "scope_mount" 0 0 0` after the last existing attachment."""
    text = open(path, "r", newline="").read()
    eol = eol_of(text)
    lines = text.split(eol)
    last = -1
    top = -1
    for i, line in enumerate(lines):
        m = re.match(r'\s*\$attachment\s+(\d+)\s+"([^"]+)"', line)
        if m:
            if m.group(2) == BONE:
                return
            last, top = i, max(top, int(m.group(1)))
    lines.insert(last + 1, '$attachment %d "%s" 0 0 0' % (top + 1, BONE))
    open(path, "w", newline="").write(eol.join(lines))


def build_galil(skins, work, px):
    src = os.path.join(skins, "build_galil")
    dst = os.path.join(work, "galil")
    os.makedirs(dst, exist_ok=True)
    for f in GALIL_FILES:
        shutil.copy2(os.path.join(src, f), os.path.join(dst, f))
    for d in GALIL_DIRS:
        t = os.path.join(dst, d)
        if os.path.isdir(t):
            shutil.rmtree(t)
        shutil.copytree(os.path.join(src, d), t)
    smds = [os.path.join(dst, f) for f in ("Hands.smd", "REF.smd", "p_galil_ref.smd")]
    for d in GALIL_DIRS:
        smds += [os.path.join(dst, d, f) for f in os.listdir(os.path.join(dst, d)) if f.endswith(".smd")]
    changed = 0
    for p in smds:
        is_p = "p_galil" in p
        if add_bone_smd(p, GALIL_BONE["parent"], GALIL_BONE["p_pos"] if is_p else GALIL_BONE["pos"]):
            changed += 1
    print("galil: bone added to %d of %d smd files" % (changed, len(smds)))
    for qc in ("v_galil.qc", "p_galil.qc"):
        add_attachment_qc(os.path.join(dst, qc))
        r = subprocess.run([px, qc], cwd=dst, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        if r.returncode != 0 or not os.path.exists(os.path.join(dst, qc[:-3] + ".mdl")):
            sys.exit("pxstudiomdl failed for " + qc)
        print("galil: compiled", qc)


# ---------------- the binary insert (plain GoldSrc v10 models only) ----------------
HDR_BASE = 4 + 4 + 64 + 4 + 60
FIELDS = ["flags", "numbones", "boneindex", "numbonectl", "bonectlindex", "numhb", "hbindex", "numseq", "seqindex", "numseqgroups", "seqgroupindex",
          "numtex", "texindex", "texdataindex", "numskinref", "numskinfam", "skinindex", "numbodyparts", "bodypartindex", "numatt", "attindex",
          "hdr2index", "soundindex", "numsoundgroups", "soundgroupindex", "numtrans", "transindex"]
IDX_FIELDS = ["boneindex", "bonectlindex", "hbindex", "seqindex", "seqgroupindex", "texindex", "texdataindex", "skinindex", "bodypartindex", "attindex",
              "hdr2index", "soundindex", "soundgroupindex", "transindex"]
SEQ = 176
SEQ_FMT = "<32sf10i3f2i3f3f2i2i2f2f6i"


def insert_bone_mdl(data, parent_name, pos, rot=(0.0, 0.0, 0.0)):
    d = bytearray(data)
    assert d[:4] == b"IDST" and struct.unpack_from("<i", d, 4)[0] == 10
    h = {n: struct.unpack_from("<i", d, HDR_BASE + 4 * k)[0] for k, n in enumerate(FIELDS)}
    if h["flags"] & 0xC0000000 or h["hdr2index"]:
        raise SystemExit("extended model: the binary insert does not handle it")
    assert struct.calcsize(SEQ_FMT) == SEQ, struct.calcsize(SEQ_FMT)
    nb = h["numbones"]
    names = [struct.unpack_from("<32s", d, h["boneindex"] + 112 * i)[0].split(b"\0")[0].decode() for i in range(nb)]
    if BONE in names:
        return bytes(d), False
    parent = names.index(parent_name)
    seqs = []
    for s in range(h["numseq"]):
        o = h["seqindex"] + SEQ * s
        seqs.append((o, list(struct.unpack_from(SEQ_FMT, d, o))))
    # field order: 0 label, 1 fps, 2 flags, 3 activity, 4 actweight, 5 numevents, 6 eventindex, 7 numframes, 8 numpivots, 9 pivotindex, 10 motiontype,
    # 11 motionbone, 12-14 linearmovement, 15 automovepos, 16 automoveangle, 17-19 bbmin, 20-22 bbmax, 23 numblends, 24 animindex

    # the insertions (old position, bytes): the new bone after the last bone, one empty animation after every blend's array
    newbone = struct.pack("<32sii6i6f6f", BONE.encode(), parent, 0, *([-1] * 6), pos[0], pos[1], pos[2], rot[0], rot[1], rot[2], 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
    assert len(newbone) == 112
    ins = [(h["boneindex"] + 112 * nb, newbone)]
    for o, f in seqs:
        if f[24] <= 0:
            continue
        for b in range(f[23]):
            ins.append((f[24] + b * nb * 12 + nb * 12, b"\0" * 12))
    ins.sort(key=lambda t: t[0])

    def shift(p):
        return sum(len(x) for q, x in ins if q <= p)

    def np_(p):
        return p + shift(p)

    new = bytearray()
    last = 0
    for q, x in ins:
        new += d[last:q]
        new += x
        last = q
    new += d[last:]

    def fix_index(oldpos):
        v = struct.unpack_from("<i", d, oldpos)[0]
        if v > 0:
            struct.pack_into("<i", new, np_(oldpos), np_(v))

    struct.pack_into("<i", new, HDR_BASE + 4 * FIELDS.index("numbones"), nb + 1)
    for n in IDX_FIELDS:
        fix_index(HDR_BASE + 4 * FIELDS.index(n))
    struct.pack_into("<i", new, 4 + 4 + 64, len(new))
    for o, f in seqs:
        if f[5] > 0:
            fix_index(o + 52)
        if f[8] > 0:
            fix_index(o + 64)
        fix_index(o + 88)
        fix_index(o + 92)
        fix_index(o + 124)
        for b in range(f[23] if f[24] > 0 else 0):
            for bi in range(nb):
                sp = f[24] + (b * nb + bi) * 12
                for k in range(6):
                    off = struct.unpack_from("<H", d, sp + 2 * k)[0]
                    if off:
                        nv = np_(sp + off) - np_(sp)
                        assert 0 < nv < 65536, "animation offset overflow"
                        struct.pack_into("<H", new, np_(sp) + 2 * k, nv)
    for i in range(h["numtex"]):
        fix_index(h["texindex"] + 80 * i + 76)
    for i in range(h["numbodyparts"]):
        bp = h["bodypartindex"] + 76 * i
        nmodels = struct.unpack_from("<i", d, bp + 64)[0]
        fix_index(bp + 72)
        mi = struct.unpack_from("<i", d, bp + 72)[0]
        for j in range(nmodels):
            mo = mi + 112 * j
            nmesh, meshindex = struct.unpack_from("<ii", d, mo + 72)
            for k in (76, 84, 88, 96, 100, 108):
                fix_index(mo + k)
            for me in range(nmesh):
                mp = meshindex + 20 * me
                fix_index(mp + 4)
                fix_index(mp + 16)
    return bytes(new), True


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--skins", required=True)
    ap.add_argument("--work", required=True)
    ap.add_argument("--pxstudiomdl", required=True)
    ap.add_argument("--mp7", required=True, help="the installed models/weapons/mp-7/p_mp-7.mdl to start from (its own p_ model)")
    a = ap.parse_args()
    os.makedirs(a.work, exist_ok=True)
    build_galil(a.skins, a.work, a.pxstudiomdl)
    data = open(a.mp7, "rb").read()
    out, changed = insert_bone_mdl(data, MP7_BONE["parent"], MP7_BONE["pos"], MP7_BONE["rot"])
    dst = os.path.join(a.work, "mp-7")
    os.makedirs(dst, exist_ok=True)
    open(os.path.join(dst, "p_mp-7.mdl"), "wb").write(out)
    print("mp-7: p_mp-7.mdl written, bone %s" % ("added" if changed else "was there"))


if __name__ == "__main__":
    main()
