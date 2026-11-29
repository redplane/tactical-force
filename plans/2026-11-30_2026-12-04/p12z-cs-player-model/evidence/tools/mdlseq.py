import struct, sys
d = open(sys.argv[1], 'rb').read()
ident, ver = struct.unpack_from('<4si', d, 0)
print(ident, ver, d[8:72].split(b'\0')[0])
numbones, boneindex, nbc, bci, nhb, hbi, numseq, seqindex = struct.unpack_from('<8i', d, 140)
print('bones', numbones, 'hitboxes', nhb, 'seqs', numseq)
for i in range(numbones):
    o = boneindex + i*112
    name = d[o:o+32].split(b'\0')[0].decode(); parent = struct.unpack_from('<i', d, o+32)[0]
    print('  bone', i, name, parent)
for i in range(numseq):
    o = seqindex + i*176
    label = d[o:o+32].split(b'\0')[0].decode()
    fps, flags, act, actw, nev, evi, nfr = struct.unpack_from('<f6i', d, o+32)
    mt, mb = struct.unpack_from('<2i', d, o+68)
    lm = struct.unpack_from('<3f', d, o+76)
    nbl = struct.unpack_from('<i', d, o+120)[0]
    bt = struct.unpack_from('<2i', d, o+128); bs = struct.unpack_from('<2f', d, o+136); be = struct.unpack_from('<2f', d, o+144)
    print(f'{i:3d} {label:24s} fps={fps:5.1f} fr={nfr:3d} loop={flags&1} act={act:3d} w={actw} ev={nev} mt={mt:#x} lm=({lm[0]:.1f},{lm[1]:.1f},{lm[2]:.1f}) blends={nbl} bt={bt[0]:#x} {bs[0]:.0f}..{be[0]:.0f}')
print('bonecontrollers', nbc)
for i in range(nbc):
    o = bci + i*24
    print('  ctl', struct.unpack_from('<2i2f2i', d, o))
for i in range(numseq):
    o = seqindex + i*176
    label = d[o:o+32].split(b'\0')[0].decode()
    bt = struct.unpack_from('<2i', d, o+128); bs = struct.unpack_from('<2f', d, o+136); be = struct.unpack_from('<2f', d, o+144)
    if 'ak47' in label or 'rifle' in label or 'carbine' in label: print('blend2', label, bt, bs, be)
