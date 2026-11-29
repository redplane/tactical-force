import struct, sys, math
d = open(sys.argv[1], 'rb').read()
numbones, boneindex = struct.unpack_from('<2i', d, 140)
numseq, seqindex = struct.unpack_from('<2i', d, 164)
bones = []
for i in range(numbones):
    o = boneindex + i*112
    name = d[o:o+32].split(b'\0')[0].decode(); parent = struct.unpack_from('<i', d, o+32)[0]
    val = struct.unpack_from('<6f', d, o+64); sc = struct.unpack_from('<6f', d, o+88)
    bones.append((name, parent, val, sc))
seqs = {}
for i in range(numseq):
    o = seqindex + i*176
    label = d[o:o+32].split(b'\0')[0].decode()
    nbl, animindex = struct.unpack_from('<2i', d, o+120); seqgroup = struct.unpack_from('<i', d, o+156)[0]
    seqs.setdefault(label, (nbl, animindex, seqgroup))
def matmul(a, b):
    return [[sum(a[i][k]*b[k][j] for k in range(4)) for j in range(4)] for i in range(4)]
def local(p, a):
    x, y, z = a
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    Rx = [[1,0,0],[0,cx,-sx],[0,sx,cx]]; Ry = [[cy,0,sy],[0,1,0],[-sy,0,cy]]; Rz = [[cz,-sz,0],[sz,cz,0],[0,0,1]]
    m3 = lambda A,B: [[sum(A[i][k]*B[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    R = m3(Rz, m3(Ry, Rx))
    return [R[0]+[p[0]], R[1]+[p[1]], R[2]+[p[2]], [0,0,0,1]]
def pose(label, blend, frame=0):
    nbl, animindex, sg = seqs[label]
    assert sg == 0
    base = animindex + blend*numbones*12
    world = []
    for bi, (name, parent, val, sc) in enumerate(bones):
        offs = struct.unpack_from('<6H', d, base + bi*12)
        v = []
        for j in range(6):
            x = val[j]
            if offs[j]:
                pv = base + bi*12 + offs[j]
                k = frame
                valid, total = d[pv], d[pv+1]
                while total <= k:
                    k -= total; pv += (valid+1)*2; valid, total = d[pv], d[pv+1]
                idx = k+1 if valid > k else valid
                raw = struct.unpack_from('<h', d, pv + idx*2)[0]
                x += raw*sc[j]
            v.append(x)
        m = local(v[:3], v[3:])
        world.append(m if parent < 0 else matmul(world[parent], m))
    return {bones[i][0]: (world[i][0][3], world[i][1][3], world[i][2][3]) for i in range(numbones)}
dist = lambda a, b: math.sqrt(sum((a[i]-b[i])**2 for i in range(3)))
for ext in sys.argv[2:]:
    for stance in ('ref', 'crouch'):
        lab = f'{stance}_aim_{ext}'
        if lab not in seqs: continue
        P = pose(lab, 4)
        h, n, rh, lh, pel = P['Bip01 Head'], P['Bip01 Neck'], P['Bip01 R Hand'], P['Bip01 L Hand'], P['Bip01 Pelvis']
        print(f'{lab:22s} head-Rhand={dist(h,rh):5.1f} head-Lhand={dist(h,lh):5.1f} hands={dist(rh,lh):5.1f} headZ-pelvisZ={h[2]-pel[2]:5.1f} Rhand=({rh[0]-pel[0]:.1f},{rh[1]-pel[1]:.1f},{rh[2]-pel[2]:.1f}) Lhand=({lh[0]-pel[0]:.1f},{lh[1]-pel[1]:.1f},{lh[2]-pel[2]:.1f}) head=({h[0]-pel[0]:.1f},{h[1]-pel[1]:.1f},{h[2]-pel[2]:.1f})')
