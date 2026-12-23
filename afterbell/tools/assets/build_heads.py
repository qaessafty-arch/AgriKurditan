"""Builds the heads of Rojan's people from MakeHuman's CC0 data
(npm package ara3d-data, assets/LICENSE.txt). Writes one .glb with six
heads (skin, eyes, brows and beard in one texture, UV2 = weight of the
Head and neck_01 bones) in the game skeleton's rest space.
  python3 -I build_heads.py ASSETS_DIR OUT_DIR
"""
import gzip, json, struct, sys, os
import numpy as np
from PIL import Image, ImageFilter
A, OUT = sys.argv[1].rstrip('/') + '/', sys.argv[2].rstrip('/') + '/'
T = {'Uint32Array': '<u4', 'Float32Array': '<f4', 'Uint8Array': 'u1', 'Uint16Array': '<u2'}

def pack(f):
    b = gzip.decompress(open(A + f, 'rb').read())
    n = struct.unpack('<I', b[4:8])[0]
    j = json.loads(b[8:8 + n])
    return j['meta'], {a['name']: np.frombuffer(b, T[a['type']], a['length'], 8 + n + a['offset']) for a in j['arrays']}

M, B = pack('base.pack')
TM, TA = pack('targets.pack')
P0 = B['positions'].reshape(-1, 3).astype(float)
FV, FU, UV = B['faceVerts'].reshape(-1, 4), B['faceUVs'].reshape(-1, 4), B['uvs'].reshape(-1, 2)

def tgt(n):
    o, c, s = TM['targets'][n]
    idx = np.cumsum(TA['idx'][o:o + c].astype(int))
    # indices and offsets are both stored as running differences
    d = np.stack([np.cumsum((TA[k + 'lo'][o:o + c].astype(np.uint16) | (TA[k + 'hi'][o:o + c].astype(np.uint16) << 8)).astype(np.int16), dtype=np.int16) for k in 'xyz'], 1) * s
    return idx, d

def sm(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

# vertex weights to our three bones
bn = [b['name'] for b in M['bones']]
NECK = {i for i, n in enumerate(bn) if n.startswith('neck')}
def chain(i):
    while i is not None:
        n = bn[i]
        if n == 'head': return 0
        if n.startswith('neck'): return 1
        p = M['bones'][i].get('parent'); i = bn.index(p) if p in bn else None
    return 2
grp = [chain(i) for i in range(len(bn))]
W = np.zeros((len(P0), 3))
for v in range(len(P0)):
    for k in range(B['wOff'][v], B['wOff'][v + 1]):
        W[v, grp[B['wBone'][k]]] += B['wVal'][k]
W /= np.maximum(W.sum(1, keepdims=True), 1e-6)

# (name, morphs, skin, tint, hair colour, brow, moustache, beard, stubble)
LOOKS = [
    ('adult', {'macrodetails/caucasian-male-young': .7, 'macrodetails/caucasian-male-old': .3, 'nose/nose-hump-incr': .5, 'nose/nose-scale-vert-incr': .25, 'nose/nose-point-down': .25, 'head/head-rectangular': .35, 'chin/chin-width-incr': .3},
     'middleage_caucasian_male', (.93, .84, .74), (.10, .075, .055), 1.0, 1.0, 0, .55),
    ('young', {'macrodetails/caucasian-male-young': 1, 'nose/nose-hump-incr': .25, 'head/head-oval': .4, 'nose/nose-scale-horiz-decr': .2},
     'young_caucasian_male2', (.96, .88, .79), (.09, .065, .05), .85, .3, 0, .35),
    ('bearded', {'macrodetails/caucasian-male-young': .55, 'macrodetails/caucasian-male-old': .45, 'nose/nose-hump-incr': .35, 'nose/nose-scale-horiz-incr': .3, 'head/head-square': .45, 'eyebrows/eyebrows-trans-down': .4, 'cheek/l-cheek-bones-incr': .4, 'cheek/r-cheek-bones-incr': .4},
     'middleage_caucasian_male', (.88, .78, .67), (.115, .082, .06), 1.0, 1.0, 1.0, .6),
    ('elder', {'macrodetails/caucasian-male-old': 1, 'nose/nose-hump-incr': .55, 'nose/nose-scale-vert-incr': .3, 'nose/nose-point-down': .4, 'ears/l-ear-scale-incr': .3, 'ears/r-ear-scale-incr': .3},
     'old_caucasian_male', (.90, .80, .70), (.42, .39, .36), .8, 1.0, .75, .4),
    ('woman', {'macrodetails/caucasian-female-young': 1, 'nose/nose-hump-incr': .25, 'nose/nose-scale-vert-incr': .1, 'head/head-oval': .4},
     'young_caucasian_female2', (.94, .86, .77), (.09, .065, .05), .55, 0, 0, 0),
    ('matron', {'macrodetails/caucasian-female-young': .35, 'macrodetails/caucasian-female-old': .65, 'nose/nose-hump-incr': .4, 'nose/nose-point-down': .2},
     'middleage_caucasian_female', (.91, .81, .71), (.16, .13, .11), .7, 0, 0, 0),
]
N = len(LOOKS)
CW, CH = 512, 1024
U0, U1, V0, V1 = .632, 1.0, .165, .87     # the head's part of the skin (image space)
NCK = (6, 1024 - 106, 90, 100)              # the neck's corner
EYE = (6, 6, 92)                           # the eye's square inside a cell (free corner)
atlas = Image.new('RGB', (CW * N, CH))
EM, EA = pack('proxies/eyes_low-poly.pack')
meshes = []
for li, (name, morph, skin, tint, hair, brow, mous, beard, stub) in enumerate(LOOKS):
    P = P0.copy()
    age = {'macrodetails/universal-%s-young-averagemuscle-averageweight' % ('female' if name in ('woman', 'matron') else 'male'): 1.0}
    for n, w in {**age, **morph}.items():
        if n not in TM['targets']: print('no morph', n); continue
        i, d = tgt(n)
        if len(i): P[i] += d * w
    J = lambda n: P[M['joints'][n]].mean(0)
    eye = (J('eye.L____head') + J('eye.R____head')) / 2
    mouth = P[tgt('mouth/mouth-scale-horiz-incr')[0]]; mouth = mouth[mouth[:, 2] > np.percentile(mouth[:, 2], 60)].mean(0); mouth[0] = 0
    # heights below were set on the first man; shorter people's are shifted
    if li == 0: eye0 = eye[1]
    dy = eye[1] - eye0
    skinf = (FV.max(1) < 13380)
    top = P[:13380, 1].max()
    hv = P[:13380]; front = hv[(abs(hv[:, 0]) < .08) & (hv[:, 2] > eye[2] - .6)]
    chin_y = front[(front[:, 1] < mouth[1] - .2) & (front[:, 1] > mouth[1] - .8) & (front[:, 2] > mouth[2] - .45)][:, 1].min()
    nose = front[(front[:, 1] < eye[1]) & (front[:, 1] > mouth[1])]; nose = nose[nose[:, 2].argmax()]
    # hair as a function of place on the face
    def masks(p):
        x, y, z = abs(p[..., 0]), p[..., 1], p[..., 2]
        fr = sm(eye[2] - .95, eye[2] - .55, z)
        lips = np.sqrt((x / .27) ** 2 + ((y - mouth[1]) / .105) ** 2)
        mo_line = mouth[1] + .122 - .42 * np.maximum(x - .14, 0)
        mo = np.exp(-((y - mo_line) / .070) ** 4) * (1 - sm(.30, .40, x)) * sm(mouth[2] - .5, mouth[2] - .25, z) * sm(.7, .95, lips) * (1 - sm(mouth[1] + .19, mouth[1] + .25, y))
        jaw = chin_y - .02 + np.clip(eye[2] - .15 - z, 0, 1.2) * .52     # the jaw's lower edge, rising to the ear
        cheek = mouth[1] - .02 + np.clip((mouth[2] - z) / 1.0, 0, 1) * (eye[1] - .12 - mouth[1])
        be = (1 - sm(cheek - .10, cheek + .13, y)) * sm(-.16, .04, y - jaw) * sm(.95, 1.2, lips) * sm(eye[2] - 1.0, eye[2] - .86, z) * (1 - sm(.77, .83, x))
        arch = eye[1] + .185 + .03 * np.sin(np.clip((x - .1) / .45, 0, 1) * np.pi) - .05 * np.clip((x - .38) / .2, 0, 1)
        br = np.exp(-((y - arch) / (.052 * (1.15 - .5 * np.clip((x - .15) / .42, 0, 1)))) ** 2) * sm(.09, .17, x) * (1 - sm(.46, .60, x)) * sm(eye[2] - .5, eye[2] - .1, z)
        return br, mo, be * 1.0, lips
    # position of every texel of the head's skin
    keep = skinf & (P[FV][:, :, 1].min(1) > 5.45 + dy) & (P[FV][:, :, 1].mean(1) < eye[1] + .98)
    neckish = np.linalg.norm(P[FV].mean(1)[:, [0, 2]] - np.array([0, .2]), axis=1)
    keep &= ~((P[FV][:, :, 1].mean(1) < 6.25 + dy) & (neckish > .72))
    keep &= ~((P[FV][:, :, 1].min(1) < eye[1] - 1.42) & (np.abs(P[FV][:, :, 0]).max(1) > (.66 if name in ('woman', 'matron') else .80)))   # inside the collar
    fv, fu = FV[keep], FU[keep]
    uv = UV.copy(); uv[:, 1] = 1 - uv[:, 1]
    q = np.stack([(uv[:, 0] - U0) / (U1 - U0) * CW, (uv[:, 1] - V0) / (V1 - V0) * CH], 1)
    # the neck belongs to the torso's part of the skin: it gets its own corner
    nk = uv[:, 0] < U0 - .02
    q[nk] = np.stack([NCK[0] + np.clip((uv[nk, 0] - .22) / .32, 0, 1) * NCK[2], NCK[1] + np.clip((uv[nk, 1] - .02) / .2, 0, 1) * NCK[3]], 1)
    inside = (nk[fu].all(1) & (P[fv][:, :, 1].max(1) < eye[1] - .3)) | ~nk[fu].any(1) & ((q[fu][:, :, 0].min(1) > -1) & (q[fu][:, :, 0].max(1) < CW + 1) & (q[fu][:, :, 1].min(1) > -1) & (q[fu][:, :, 1].max(1) < CH + 1))
    fv, fu = fv[inside], fu[inside]      # drops the mouth's inside
    pos = np.zeros((CH, CW, 3)); hit = np.zeros((CH, CW), bool)
    tri = np.concatenate([fv[:, [0, 1, 2]], fv[:, [0, 2, 3]]]); tru = np.concatenate([fu[:, [0, 1, 2]], fu[:, [0, 2, 3]]])
    good = (tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 0] != tri[:, 2]); tri, tru = tri[good], tru[good]
    for t, u in zip(tri, tru):
        a, b, c = q[u]
        x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int) - 1; x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 1
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, CW), min(y1, CH)
        if x1 <= x0 or y1 <= y0: continue
        X, Y = np.meshgrid(np.arange(x0, x1) + .5, np.arange(y0, y1) + .5)
        D = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(D) < 1e-9: continue
        l1 = ((X - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (Y - a[1])) / D
        l2 = ((b[0] - a[0]) * (Y - a[1]) - (X - a[0]) * (b[1] - a[1])) / D
        ok = (l1 > -.15) & (l2 > -.15) & (l1 + l2 < 1.15)
        p = P[t[0]] + l1[..., None] * (P[t[1]] - P[t[0]]) + l2[..., None] * (P[t[2]] - P[t[0]])
        pos[y0:y1, x0:x1][ok] = p[ok]; hit[y0:y1, x0:x1] |= ok
    im = Image.open(A + 'textures/skin_%s.jpg' % skin).convert('RGB')
    s = im.size[0]
    im = im.crop((int(U0 * s), int(V0 * s), int(U1 * s), int(V1 * s))).resize((CW, CH), Image.LANCZOS)
    c = np.asarray(im).astype(float) / 255
    c[-300:, -40:] = np.where(c[-300:, -40:].std(-1, keepdims=True) < .004, c[600, 300], c[-300:, -40:])
    nim = Image.open(A + 'textures/skin_%s.jpg' % skin).convert('RGB').crop((int(.22 * s), int(.02 * s), int(.54 * s), int(.22 * s))).resize((NCK[2] + 12, NCK[3] + 12))
    c[NCK[1] - 6:NCK[1] + NCK[3] + 6, 0:NCK[2] + 12] = np.asarray(nim).astype(float)[:, :] / 255
    c = c * np.array(tint)
    br, mo, be, lips = masks(pos)
    fem = name in ('woman', 'matron')
    if not fem: c = np.where((lips < 1)[..., None] & hit[..., None], c * np.array([.86, .80, .80]), c)     # lips less pink
    rng = np.random.default_rng(li + 3)
    def strokes(sx, sy):    # noise drawn out along the hair
        n = Image.fromarray((rng.random((CH, CW)) * 255).astype('u1'))
        n = np.asarray(n.resize((CW, CH)).filter(ImageFilter.BoxBlur((sx, sy)))).astype(float)
        return np.clip((n - n.mean()) / (n.std() + 1e-6) * .22 + .5, 0, 1)
    hx, hy = strokes(3, .6), strokes(.6, 3)      # the face lies on its side in the texture
    hc = np.array(hair)
    def lay(c, a, tone):
        a = np.clip(a, 0, 1)[..., None] * hit[..., None]
        return c * (1 - a) + (hc * (.5 + 1.5 * tone[..., None]) + .02) * a
    c = lay(c, be * stub * (.35 + .45 * hx), hx)
    # the edge of a beard is single hairs, not a line
    be = sm(.22, .80, be + (hx - .5) * 2.6 * be * (1 - be))
    c = lay(c, be * beard * (.62 + .6 * hx), hx)
    c = lay(c, mo * mous * (.9 + .6 * hx), hx)
    c = lay(c, br * brow * (.85 + .5 * hy), hy)
    # cropped hair: behind the ears and temples, above the brow
    x, y, z = abs(pos[..., 0]), pos[..., 1], pos[..., 2]
    sc = np.maximum(sm(eye[1] - .25, eye[1] + .05, y) * (1 - sm(eye[2] - .98, eye[2] - .86, z)), sm(eye[1] + .0, eye[1] + .15, y) * (1 - sm(eye[2] - .74, eye[2] - .58, z)))
    sc = np.maximum(sc, sm(eye[1] + .62, eye[1] + .74, y))
    if fem:     # a lower hairline, and hair drawn back over the temples
        sc = np.maximum(sc, np.maximum(sm(eye[1] + .40, eye[1] + .52, y), sm(eye[1] - .15, eye[1] + .05, y) * (1 - sm(eye[2] - .66, eye[2] - .52, z))))
    c = lay(c, sc * (.92 if fem else .82), hx)
    cell = Image.fromarray((np.clip(c, 0, 1) * 255).astype('u1'))
    e = np.asarray(Image.open(A + 'textures/eyes_%s.png' % ('darkbrown' if li != 3 else 'brown')).convert('RGB').resize((EYE[2], EYE[2]), Image.LANCZOS)).astype(float) * np.array([.80, .76, .72])
    cell.paste(Image.fromarray(e.astype('u1')), EYE[:2])
    atlas.paste(cell, (li * CW, 0))
    # the beard and moustache stand off the skin
    nrm = np.zeros_like(P)
    for t in (tri[:, [0, 1, 2]],):
        n = np.cross(P[t[:, 1]] - P[t[:, 0]], P[t[:, 2]] - P[t[:, 0]])
        for k in range(3): np.add.at(nrm, t[:, k], n)
    nrm /= np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-9)
    _, vm, vb, _ = masks(P)
    P = P + nrm * (vb * beard * .07 + vm * mous * .045)[:, None]
    P[:, 1] -= vb * beard * .05 * sm(chin_y + .25, chin_y, P[:, 1])
    # eyes
    r, w, o = EA['refs'].reshape(-1, 3), EA['weights'].reshape(-1, 3), EA['offsets'].reshape(-1, 3)
    sc = np.array([abs(P[a, k] - P[b, k]) / d for k, (a, b, d) in enumerate(EM['scale'])])
    ep = (P[r] * w[..., None]).sum(1) + o * sc
    ef, eu = EA['faceVerts'].reshape(-1, 4), EA['faceUVs'].reshape(-1, 4); euv = EA['uvs'].reshape(-1, 2)
    et = np.concatenate([ef[:, [0, 1, 2]], ef[:, [0, 2, 3]]]); eut = np.concatenate([eu[:, [0, 1, 2]], eu[:, [0, 2, 3]]])
    g = (et[:, 0] != et[:, 1]) & (et[:, 1] != et[:, 2]) & (et[:, 0] != et[:, 2]); et, eut = et[g], eut[g]
    # into the game skeleton's rest space: the eyes and the crown decide
    k = (1.782 - 1.656) / (top - ep[:, 1].mean()); k = min(max(k, .098), .106)
    off = np.array([0, 1.656 - ep[:, 1].mean() * k, .0745 - ep[:, 2].max() * k])
    verts, uvs, wts, idx, seen = [], [], [], [], {}
    def add(p, u, wt, key):
        if key not in seen:
            seen[key] = len(verts); verts.append(p * k + off); uvs.append(u); wts.append(wt)
        return seen[key]
    for t, u in zip(tri, tru):
        for a, b in zip(t, u):
            idx.append(add(P[a], ((q[b, 0] + li * CW) / (CW * N), q[b, 1] / CH), W[a], (a, b)))
    for t, u in zip(et, eut):
        for a, b in zip(t, u):
            x, y = EYE[0] + euv[b, 0] * EYE[2], EYE[1] + (1 - euv[b, 1]) * EYE[2]
            idx.append(add(ep[a], ((x + li * CW) / (CW * N), y / CH), np.array([1., 0, 0]), ('e', a, b)))
    v = np.array(verts); ix = np.array(idx).reshape(-1, 3)
    # smooth normals across the texture's seams
    keyv = np.round(v * 1e5).astype(np.int64); _, inv = np.unique(keyv, axis=0, return_inverse=True); inv = inv.ravel()
    fn = np.cross(v[ix[:, 1]] - v[ix[:, 0]], v[ix[:, 2]] - v[ix[:, 0]]); acc = np.zeros((inv.max() + 1, 3))
    for z in range(3): np.add.at(acc, inv[ix[:, z]], fn)
    n = acc[inv]; n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    if name in ('woman', 'matron'):      # the throat's foot goes in behind the collar
        t = np.clip((1.462 - v[:, 1]) / .03, 0, 1) * np.clip((v[:, 2] + .03) / .04, 0, 1); v[:, 2] -= .03 * t
    print(name, 'k=%.4f' % k, 'verts', len(v), 'tris', len(ix), 'min', v.min(0).round(3), 'max', v.max(0).round(3), 'chin', round(chin_y * k + off[1], 3))
    meshes.append((name, v, n, np.array(uvs), np.array(wts), ix))
os.makedirs(OUT, exist_ok=True)
atlas.save(OUT + 'T_Men_Heads.png', optimize=True)
g = {'asset': {'version': '2.0', 'generator': 'tools/assets/build_heads.py'}, 'scene': 0, 'scenes': [{'nodes': []}], 'nodes': [], 'meshes': [], 'accessors': [], 'bufferViews': [], 'buffers': []}
buf = b''
def acc(a, typ, comp, target):
    global buf
    while len(buf) % 4: buf += b'\0'
    d = a.tobytes(); g['bufferViews'].append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': len(d), 'target': target}); buf += d
    e = {'bufferView': len(g['bufferViews']) - 1, 'componentType': comp, 'count': len(a), 'type': typ}
    if typ == 'VEC3': e['min'], e['max'] = a.min(0).tolist(), a.max(0).tolist()
    g['accessors'].append(e); return len(g['accessors']) - 1
for name, v, n, u, w, ix in meshes:
    at = {'POSITION': acc(v.astype('<f4'), 'VEC3', 5126, 34962), 'NORMAL': acc(n.astype('<f4'), 'VEC3', 5126, 34962), 'TEXCOORD_0': acc(u.astype('<f4'), 'VEC2', 5126, 34962), 'TEXCOORD_1': acc(w[:, :2].astype('<f4'), 'VEC2', 5126, 34962)}
    g['meshes'].append({'name': name, 'primitives': [{'attributes': at, 'indices': acc(ix.reshape(-1).astype('<u4'), 'SCALAR', 5125, 34963)}]})
    g['nodes'].append({'name': name, 'mesh': len(g['meshes']) - 1}); g['scenes'][0]['nodes'].append(len(g['nodes']) - 1)
while len(buf) % 4: buf += b'\0'
g['buffers'].append({'byteLength': len(buf)}); js = json.dumps(g).encode(); js += b' ' * (-len(js) % 4)
open(OUT + 'men_heads.glb', 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(buf)) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(buf), 0x004E4942) + buf)
