"""Builds the heads of Rojan's people from MakeHuman's CC0 data
(npm package ara3d-data, assets/LICENSE.txt). Writes one .glb with six
heads (skin, eyes, brows and beard in one texture, UV2 = weight of the
Head and neck_01 bones) in the game skeleton's rest space.
  python3 -I build_heads.py ASSETS_DIR OUT_DIR
"""
import gzip, json, struct, sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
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

SS = 3      # hairs are drawn this many times finer than the texture

def hairs(rng, pos, hit, mask, way, count, long, thick, sink=1.0):
    """`count` single hairs where `mask` (0..1) allows, `long` decimetres each,
    combed in the direction way(p) on the face. Returns their cover and tone."""
    h, w = mask.shape
    gy = np.gradient(pos, axis=0); gx = np.gradient(pos, axis=1)
    m = np.where(hit, mask, 0).ravel(); m = np.where(np.linalg.norm(gx, axis=-1).ravel() < .05, m, 0)      # not across the texture's cuts
    at = rng.choice(len(m), count, p=m / m.sum()); r, c = np.divmod(at, w)
    d = way(pos[r, c]) + rng.normal(0, .16, (count, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True)
    A = np.stack([gx[r, c], gy[r, c]], -1)      # texels to decimetres
    M = np.einsum('nki,nkj->nij', A, A) + np.eye(2) * 1e-9
    step = np.linalg.solve(M, np.einsum('nki,nk->ni', A, d)[..., None])[..., 0]
    n = np.linalg.norm(step, axis=1, keepdims=True); step *= np.minimum(1, 260 / np.maximum(n, 1e-6))
    L = rng.uniform(*long, count) * (.45 + .55 * m[at])
    cover, tone = Image.new('L', (w * SS, h * SS)), Image.new('L', (w * SS, h * SS), 110)
    dc, dt = ImageDraw.Draw(cover), ImageDraw.Draw(tone)
    x, y = (c + rng.random(count)) * SS, (r + rng.random(count)) * SS
    bow = rng.normal(0, .14, count)
    for i in range(count):
        sx, sy = step[i] * L[i] * SS; b = bow[i]
        pts = [(x[i], y[i]), (x[i] + sx * .5 - sy * b, y[i] + sy * .5 + sx * b), (x[i] + sx, y[i] + sy)]
        a = int(255 * sink * rng.uniform(.6, 1)); t = int(rng.uniform(40, 215))
        dc.line(pts[:2], a, thick); dc.line(pts[1:], int(a * .75), max(thick - 1, 1)); dt.line(pts, t, thick + 1)
    f = lambda q: np.asarray(q.resize((w, h), Image.BOX)).astype(float) / 255
    return f(cover), f(tone)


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
        mo_line = mouth[1] + .108 - .46 * np.maximum(x - .13, 0)
        mo = np.exp(-((y - mo_line) / (.056 - .05 * np.clip(x - .1, 0, .3))) ** 4) * (1 - sm(.27, .37, x)) * sm(mouth[2] - .5, mouth[2] - .25, z) * sm(.7, .95, lips) * (1 - sm(mouth[1] + .150, mouth[1] + .190, y))
        # on the lip, not on the nose above it
        mo = mo * (1 - sm(.05, .13, z - (mouth[2] - .9 * x * x)) * (1 - sm(.12, .18, x)) * sm(mouth[1] + .07, mouth[1] + .12, y))
        jaw = chin_y - .02 + np.clip(eye[2] - .15 - z, 0, 1.2) * .52     # the jaw's lower edge, rising to the ear
        cheek = mouth[1] - .02 + np.clip((mouth[2] - z) / 1.0, 0, 1) * (eye[1] - .12 - mouth[1])
        be = (1 - sm(cheek - .10, cheek + .13, y)) * sm(-.16, .04, y - jaw) * sm(.80, 1.0, lips) * sm(eye[2] - 1.0, eye[2] - .86, z) * (1 - sm(.77, .83, x))
        arch = eye[1] + .185 + .03 * np.sin(np.clip((x - .1) / .45, 0, 1) * np.pi) - .05 * np.clip((x - .38) / .2, 0, 1)
        br = np.exp(-((y - arch) / (.040 * (1.15 - .5 * np.clip((x - .15) / .42, 0, 1)))) ** 2) * sm(.10, .24, x) * (1 - sm(.44, .60, x)) * sm(eye[2] - .5, eye[2] - .1, z)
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
    X, Y, Z = abs(pos[..., 0]), pos[..., 1], pos[..., 2]
    spot = lambda px, py, rx, ry: np.exp(-(((X - px) / rx) ** 2 + ((Y - py) / ry) ** 2)) * sm(eye[2] - .9, eye[2] - .4, Z)
    ear = sm(.72, .82, X) * (Y > eye[1] - .7) * (Y < eye[1] + .4)
    blood = .55 * spot(.42, eye[1] - .42, .22, .20) + .6 * spot(0, nose[1], .16, .15) + .5 * ear
    tired = spot(eye[0] if eye[0] > .1 else .32, eye[1] - .16, .20, .07)
    c = np.where(hit[..., None], c * (1 - blood[..., None] * np.array([.03, .22, .21])) * (1 - tired[..., None] * np.array([.20, .23, .17])), c)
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
    side = lambda p: np.sign(p[:, :1])
    down = lambda p: np.concatenate([side(p) * .18, np.full((len(p), 1), -1.0), np.full((len(p), 1), .12)], 1)
    out_ = lambda p: np.concatenate([side(p), np.full((len(p), 1), -.55) - np.clip(np.abs(p[:, :1]) - .12, 0, .3) * 2, np.zeros((len(p), 1))], 1)
    arch_ = lambda p: np.concatenate([side(p), 1.0 - np.clip(np.abs(p[:, :1]) - .08, 0, .6) * 3.2, np.zeros((len(p), 1))], 1)
    def grow(c, mask, way, count, long, under, thick=2, sink=1.0):
        # skin shadowed by the hair's roots, then the hairs
        a = np.clip(mask * under, 0, 1)[..., None] * hit[..., None]
        c = c * (1 - a) + (c * .30 + hc * .5) * a
        cov, tone = hairs(rng, pos, hit, np.clip(mask, 0, 1), way, count, long, thick, sink)
        return lay(c, cov, tone * .55)
    if beard: c = grow(c, sm(.15, .85, be) * beard, down, 15000, (.10, .22), .80)
    elif stub: c = grow(c, be * stub, down, 5200, (.02, .045), .10, 1, .75)
    if mous: c = grow(c, sm(.35, 1, mo) * mous, out_, int(4200 * mous), (.07, .14), .45 + .3 * mous)
    c = grow(c, sm(.30, 1, br) * brow, arch_, int((1500 if fem else 820) * brow), (.05, .09), .55 * brow if fem else .24, 2, .9)
    # cropped hair: behind the ears and temples, above the brow
    x, y, z = abs(pos[..., 0]), pos[..., 1], pos[..., 2]
    sc = np.maximum(sm(eye[1] - .25, eye[1] + .05, y) * (1 - sm(eye[2] - .98, eye[2] - .86, z)), sm(eye[1] + .0, eye[1] + .15, y) * (1 - sm(eye[2] - .74, eye[2] - .58, z)))
    sc = np.maximum(sc, sm(eye[1] + .62, eye[1] + .74, y))
    if fem:     # a lower hairline, and hair drawn back over the temples
        sc = np.maximum(sc, np.maximum(sm(eye[1] + .40, eye[1] + .52, y), sm(eye[1] - .15, eye[1] + .05, y) * (1 - sm(eye[2] - .66, eye[2] - .52, z))))
    c = lay(c, sc * (.92 if fem else .82), hx)
    cell = Image.fromarray((np.clip(c, 0, 1) * 255).astype('u1'))
    # eyes: the source's iris is red; ours keeps its pattern in brown, with a
    # dark rim, and whites that are not paper
    e = np.asarray(Image.open(A + 'textures/eyes_brown.png').convert('RGB')).astype(float) / 255
    es = e.shape[0] / 500
    for ex, ey in ((145, 355), (353, 149)):
        yy, xx = np.mgrid[0:e.shape[0], 0:e.shape[1]] / es; q_ = np.hypot(xx - ex, yy - ey)
        l_ = e[..., :2].max(-1); iris = (1 - sm(54, 58, q_)); pupil = 1 - sm(17, 20, q_)
        tone = np.array([.25, .165, .105] if li == 3 else [.165, .100, .062]) * (.55 + 1.5 * np.clip(l_ / .5, 0, 1))[..., None] * (1 - .62 * sm(42, 55, q_))[..., None] * (1 + .35 * (1 - sm(22, 38, q_)))[..., None]
        e = e * (1 - iris[..., None]) + (tone * (1 - pupil[..., None]) + .012) * iris[..., None]
        ball = (q_ < 150) & (iris < 1); e[ball] *= (np.array([.90, .85, .80]) * (1 - .20 * sm(60, 140, q_)[..., None]))[ball]
    e = np.asarray(Image.fromarray((np.clip(e, 0, 1) * 255).astype('u1')).resize((EYE[2], EYE[2]), Image.LANCZOS)).astype(float)
    cell.paste(Image.fromarray(e.astype('u1')), EYE[:2])
    atlas.paste(cell, (li * CW, 0))
    # the beard and moustache stand off the skin
    nrm = np.zeros_like(P)
    for t in (tri[:, [0, 1, 2]],):
        n = np.cross(P[t[:, 1]] - P[t[:, 0]], P[t[:, 2]] - P[t[:, 0]])
        for k in range(3): np.add.at(nrm, t[:, k], n)
    nrm /= np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-9)
    _, vm, vb, _ = masks(P)
    P = P + nrm * (vb * beard * .06 + vm * mous * .032)[:, None]
    P[:, 1] -= vb * beard * .05 * sm(chin_y + .25, chin_y, P[:, 1])
    # what the face can do (MakeHuman's own expression morphs, CC0): how far each
    # point goes in a blink and with the mouth a little open
    MOVES = {'blink': [('eye-left-closure', 1.0), ('eye-right-closure', 1.0)], 'talk': [('mouth-open', .30)]}
    go = {}
    for mv, parts in MOVES.items():
        go[mv] = np.zeros_like(P)
        for n_, w_ in parts:
            i, d = tgt('expression/units/caucasian/' + n_); go[mv][i] += d * w_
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
    # the eyes turn about their own middles, to one side
    turned = np.zeros_like(ep)
    for s_ in (-1, 1):
        ball = np.sign(ep[:, 0]) == s_; mid = (ep[ball].min(0) + ep[ball].max(0)) / 2; a_ = np.radians(14); rel = ep[ball] - mid
        turned[ball] = np.stack([rel[:, 0] * np.cos(a_) + rel[:, 2] * np.sin(a_), rel[:, 1], -rel[:, 0] * np.sin(a_) + rel[:, 2] * np.cos(a_)], 1) - rel
    verts, uvs, wts, idx, seen, moves = [], [], [], [], {}, []
    still = np.zeros(3)
    def add(p, u, wt, key, mv=(still, still, still)):
        if key not in seen:
            seen[key] = len(verts); verts.append(p * k + off); moves.append(np.array(mv) * k); uvs.append(u); wts.append(wt)
        return seen[key]
    for t, u in zip(tri, tru):
        for a, b in zip(t, u):
            idx.append(add(P[a], ((q[b, 0] + li * CW) / (CW * N), q[b, 1] / CH), W[a], (a, b), (go['blink'][a], go['talk'][a], still)))
    for t, u in zip(et, eut):
        for a, b in zip(t, u):
            x, y = EYE[0] + euv[b, 0] * EYE[2], EYE[1] + (1 - euv[b, 1]) * EYE[2]
            idx.append(add(ep[a], ((x + li * CW) / (CW * N), y / CH), np.array([1., 0, 0]), ('e', a, b), (still, still, turned[a])))
    # the mouth's inside was left out: its opening is closed a little way in, dark
    E = {}
    for t in tri:
        for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])): E[(a, b)] = 1
    rim = [(a, b) for a, b in E if (b, a) not in E and np.linalg.norm((P[a] - mouth) * [.6, 1, .5]) < .42]
    if rim:
        inn = P[[a for a, _ in rim]].mean(0) - [0, 0, .16]; 
        # a dark patch, not one point: faces without an extent in the texture
        # have no tangents, and the relief map then lights them white
        tone = np.asarray(Image.fromarray((np.where(hit, c.mean(-1), 1) * 255).astype('u1')).filter(ImageFilter.BoxBlur(5))); r0, c0 = np.unravel_index(np.argmin(tone[8:-8, 8:-8]), (CH - 16, CW - 16)); r0 += 8; c0 += 8
        dark = lambda p: ((c0 + .5 + np.clip(p[0] / .25, -1, 1) * 4 + li * CW) / (CW * N), (r0 + .5 + np.clip((p[1] - inn[1]) / .05 + (p[2] - inn[2]) / .2, -1, 1) * 4) / CH)
        deep = go['talk'][[a for a, _ in rim]].mean(0)
        for a, b in rim:
            idx += [add(P[b], dark(P[b]), W[b], ('m', b), (still, go['talk'][b], still)), add(P[a], dark(P[a]), W[a], ('m', a), (still, go['talk'][a], still)), add(inn, dark(inn), W[a], ('m', -1), (still, deep, still))]
    print('mouth', len(rim))
    v = np.array(verts); ix = np.array(idx).reshape(-1, 3)
    # the foot of the neck goes in behind the collar
    ax_ = v[:, [0, 2]] + [0, .036]; r_ = np.linalg.norm(ax_, axis=1); most = np.interp(v[:, 1], [1.46, 1.49, 1.505, 1.525], [.058, .064, .070, .14])
    v[:, [0, 2]] = ax_ * np.minimum(1, most / np.maximum(r_, 1e-6))[:, None] - [0, .036]
    # smooth normals across the texture's seams
    keyv = np.round(v * 1e5).astype(np.int64); _, inv = np.unique(keyv, axis=0, return_inverse=True); inv = inv.ravel()
    fn = np.cross(v[ix[:, 1]] - v[ix[:, 0]], v[ix[:, 2]] - v[ix[:, 0]]); acc = np.zeros((inv.max() + 1, 3))
    for z in range(3): np.add.at(acc, inv[ix[:, z]], fn)
    n = acc[inv]; n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    if name in ('woman', 'matron'):      # the throat's foot goes in behind the collar
        t = np.clip((1.462 - v[:, 1]) / .03, 0, 1) * np.clip((v[:, 2] + .03) / .04, 0, 1); v[:, 2] -= .03 * t
    print(name, 'k=%.4f' % k, 'verts', len(v), 'tris', len(ix), 'min', v.min(0).round(3), 'max', v.max(0).round(3), 'chin', round(chin_y * k + off[1], 3))
    meshes.append((name, v, n, np.array(uvs), np.array(wts), ix, np.array(moves)))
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
for name, v, n, u, w, ix, mv in meshes:
    at = {'POSITION': acc(v.astype('<f4'), 'VEC3', 5126, 34962), 'NORMAL': acc(n.astype('<f4'), 'VEC3', 5126, 34962), 'TEXCOORD_0': acc(u.astype('<f4'), 'VEC2', 5126, 34962), 'TEXCOORD_1': acc(w[:, :2].astype('<f4'), 'VEC2', 5126, 34962)}
    # the game drives these three (player/person_face.gd)
    targets = [{'POSITION': acc(mv[:, t_].astype('<f4'), 'VEC3', 5126, 34962)} for t_ in range(3)]
    g['meshes'].append({'name': name, 'weights': [0, 0, 0], 'extras': {'targetNames': ['blink', 'talk', 'look']},
                        'primitives': [{'attributes': at, 'indices': acc(ix.reshape(-1).astype('<u4'), 'SCALAR', 5125, 34963), 'targets': targets}]})
    g['nodes'].append({'name': name, 'mesh': len(g['meshes']) - 1}); g['scenes'][0]['nodes'].append(len(g['nodes']) - 1)
while len(buf) % 4: buf += b'\0'
g['buffers'].append({'byteLength': len(buf)}); js = json.dumps(g).encode(); js += b' ' * (-len(js) % 4)
open(OUT + 'men_heads.glb', 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(buf)) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(buf), 0x004E4942) + buf)
