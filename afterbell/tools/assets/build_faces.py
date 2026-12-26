"""Builds what the fitting room makes faces from (game/player/person_look.gd,
face_kit.gd): one man's and one woman's head from MakeHuman's CC0 data (npm
package ara3d-data 1.4.0, assets/LICENSE.txt), the ways each can be shaped,
hair that follows the shape, skins, and brows, beards and marks as layers.
Every face in the game is these few files mixed in other amounts, so forty
faces cost no more than two.
  python3 -I build_faces.py ASSETS_DIR OUT_DIR WORK_DIR
OUT gets the pictures (.webp), WORK the numbers as raw arrays, which
game/tools/bake_faces.gd then packs into man.res and woman.res.
The reading of the packs and the drawing of hairs are as in build_heads.py.
"""
import gzip, json, multiprocessing, os, struct, sys, zlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import binary_closing, binary_fill_holes, binary_opening, gaussian_filter
from scipy.spatial import cKDTree
A, OUT, WORK = (p.rstrip('/') + '/' for p in sys.argv[1:4])
T = {'Uint32Array': '<u4', 'Float32Array': '<f4', 'Uint8Array': 'u1', 'Uint16Array': '<u2'}
os.makedirs(OUT, exist_ok=True); os.makedirs(WORK, exist_ok=True)


def pack(f):
    b = gzip.decompress(open(A + f, 'rb').read())
    n = struct.unpack('<I', b[4:8])[0]
    j = json.loads(b[8:8 + n])
    return j['meta'], {a['name']: np.frombuffer(b, T[a['type']], a['length'], 8 + n + a['offset']) for a in j['arrays']}


M, B = pack('base.pack')
TM, TA = pack('targets.pack')
P0 = B['positions'].reshape(-1, 3).astype(float)
FV, FU, UV = B['faceVerts'].reshape(-1, 4), B['faceUVs'].reshape(-1, 4), B['uvs'].reshape(-1, 2)
SKIN_END = 13380      # the body's own vertices come first


def tgt(n):
    o, c, s = TM['targets'][n]
    idx = np.cumsum(TA['idx'][o:o + c].astype(int))
    d = np.stack([np.cumsum((TA[k + 'lo'][o:o + c].astype(np.uint16) | (TA[k + 'hi'][o:o + c].astype(np.uint16) << 8)).astype(np.int16), dtype=np.int16) for k in 'xyz'], 1) * s
    return idx, d


def full(parts):
    out = np.zeros_like(P0)
    for n, w in parts:
        i, d = tgt(n)
        if len(i): out[i] += d * w
    return out


def sm(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


bn = [b['name'] for b in M['bones']]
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
    for k in range(B['wOff'][v], B['wOff'][v + 1]): W[v, grp[B['wBone'][k]]] += B['wVal'][k]
W /= np.maximum(W.sum(1, keepdims=True), 1e-6)

# ---------------------------------------------------------------- the shapes
two = lambda n, w=1.0: [('%s/l-%s' % tuple(n.split('/')), w), ('%s/r-%s' % tuple(n.split('/')), w)]
one = lambda n, w=1.0: [(n, w)]
PAIRS = {      # what a slider or a face's recipe moves: below nought the first, above it the second
    'face_width': (one('head/head-scale-horiz-decr'), one('head/head-scale-horiz-incr')),
    'face_length': (one('head/head-scale-vert-decr'), one('head/head-scale-vert-incr')),
    'forehead': (one('forehead/forehead-scale-vert-decr'), one('forehead/forehead-scale-vert-incr')),
    'temples': (one('forehead/forehead-temple-decr'), one('forehead/forehead-temple-incr')),
    'jaw': (one('chin/chin-bones-decr'), one('chin/chin-bones-incr')),
    'chin_width': (one('chin/chin-width-decr'), one('chin/chin-width-incr')),
    'chin_length': (one('chin/chin-height-decr'), one('chin/chin-height-incr')),
    'chin_out': (one('chin/chin-prominent-decr'), one('chin/chin-prominent-incr')),
    'cheekbones': (two('cheek/cheek-bones-decr'), two('cheek/cheek-bones-incr')),
    'cheeks': (two('cheek/cheek-volume-decr'), two('cheek/cheek-volume-incr')),
    'hollow': (two('cheek/cheek-inner-incr'), two('cheek/cheek-inner-decr')),
    'weight': (one('head/head-fat-decr'), one('head/head-fat-incr')),
    'brow_height': (one('eyebrows/eyebrows-trans-down'), one('eyebrows/eyebrows-trans-up')),
    'brow_ridge': (one('eyebrows/eyebrows-trans-backward'), one('eyebrows/eyebrows-trans-forward')),
    'brow_angle': (one('eyebrows/eyebrows-angle-down'), one('eyebrows/eyebrows-angle-up')),
    'eye_size': (two('eyes/eye-scale-decr'), two('eyes/eye-scale-incr')),
    'eye_open': (two('eyes/eye-height2-decr') + two('eyes/eye-height1-decr', .6) + two('eyes/eye-height3-decr', .6), two('eyes/eye-height2-incr') + two('eyes/eye-height1-incr', .6) + two('eyes/eye-height3-incr', .6)),
    'eye_apart': (two('eyes/eye-trans-in'), two('eyes/eye-trans-out')),
    'eye_tilt': (two('eyes/eye-corner2-down'), two('eyes/eye-corner2-up')),
    'eye_bags': (two('eyes/eye-bag-decr'), two('eyes/eye-bag-incr')),
    'nose_length': (one('nose/nose-scale-vert-decr'), one('nose/nose-scale-vert-incr')),
    'nose_width': (one('nose/nose-scale-horiz-decr'), one('nose/nose-scale-horiz-incr')),
    'nose_out': (one('nose/nose-scale-depth-decr'), one('nose/nose-scale-depth-incr')),
    'nose_hump': (one('nose/nose-hump-decr'), one('nose/nose-hump-incr')),
    'nose_tip': (one('nose/nose-point-down'), one('nose/nose-point-up')),
    'nostrils': (one('nose/nose-nostrils-width-decr'), one('nose/nose-nostrils-width-incr')),
    'mouth_width': (one('mouth/mouth-scale-horiz-decr'), one('mouth/mouth-scale-horiz-incr')),
    'mouth_height': (one('mouth/mouth-trans-down'), one('mouth/mouth-trans-up')),
    'mouth_corners': (one('mouth/mouth-angles-down'), one('mouth/mouth-angles-up')),
    'lips': (one('mouth/mouth-upperlip-height-decr') + one('mouth/mouth-lowerlip-height-decr') + one('mouth/mouth-lowerlip-volume-decr', .5), one('mouth/mouth-upperlip-height-incr') + one('mouth/mouth-lowerlip-height-incr') + one('mouth/mouth-lowerlip-volume-incr', .5)),
    'ear_size': (two('ears/ear-scale-decr'), two('ears/ear-scale-incr')),
    'ear_out': (two('ears/ear-wing-decr'), two('ears/ear-wing-incr')),
    'neck_width': (one('neck/neck-scale-horiz-decr'), one('neck/neck-scale-horiz-incr')),
    'lines': (one('mouth/mouth-laugh-lines-in'), one('mouth/mouth-laugh-lines-out')),
}
SOLO = {k: one('head/head-' + k) for k in ('oval', 'round', 'square', 'rectangular', 'triangular', 'invertedtriangular', 'diamond')}
MOVES = {'_blink': [('expression/units/caucasian/eye-left-closure', 1), ('expression/units/caucasian/eye-right-closure', 1)], '_talk': [('expression/units/caucasian/mouth-open', .30)]}
RACES = ('caucasian', 'african', 'asian')
HAIR = {'bob': 'toigo_blunt_bob', 'fringe': 'toigo_curled_under_bob_with_bangs', 'ponytail': 'ponytail01', 'bun': 'rehmanpolanski_hair_bun_brown', 'braid': 'braid01', 'long': 'long01', 'swept': 'short04', 'short': 'short02'}
# Short hair grown from the skull itself, in decimetres: how deep on top, at the sides, at the nape.
GROWN = {'short': (.27, .10, .04), 'curly': (.32, .20, .07), 'swept': (.16, .10, .08)}
CW, CH = 768, 1472
U0, U1, V0, V1 = .632, 1.0, .165, .87
NCK = (8, 1320, 132, 144)
EM, EA = pack('proxies/eyes_low-poly.pack')
SCALE_AT = sorted({i for a, b, _ in EM['scale'] for i in (a, b)})


def split(fv, fu):
    tri = np.concatenate([fv[:, [0, 1, 2]], fv[:, [0, 2, 3]]]); tru = np.concatenate([fu[:, [0, 1, 2]], fu[:, [0, 2, 3]]])
    g = (tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 0] != tri[:, 2])
    return tri[g], tru[g]


def head(sex):
    fem = sex == 'woman'; g = 'female' if fem else 'male'
    P = P0 + full([('macrodetails/universal-%s-young-averagemuscle-averageweight' % g, 1.0)])
    young = full([('macrodetails/caucasian-%s-young' % g, 1.0)])
    S = P + young      # the average person: cuts, layers and hair are decided on them
    J = lambda n: S[M['joints'][n]].mean(0)
    eye = (J('eye.L____head') + J('eye.R____head')) / 2
    mouth = S[tgt('mouth/mouth-scale-horiz-incr')[0]]; mouth = mouth[mouth[:, 2] > np.percentile(mouth[:, 2], 60)].mean(0); mouth[0] = 0
    c = S[FV]; lo = eye[1] - 1.42
    keep = (FV.max(1) < SKIN_END) & (c[:, :, 1].min(1) > eye[1] - 2.77)
    away = np.linalg.norm(c.mean(1)[:, [0, 2]] - np.array([0, .2]), axis=1)
    keep &= ~((c[:, :, 1].mean(1) < eye[1] - 1.97) & (away > .72))
    keep &= ~((c[:, :, 1].min(1) < lo) & (np.abs(c[:, :, 0]).max(1) > (.66 if fem else .80)))
    fv, fu = FV[keep], FU[keep]
    uv = UV.copy(); uv[:, 1] = 1 - uv[:, 1]
    q = np.stack([(uv[:, 0] - U0) / (U1 - U0) * CW, (uv[:, 1] - V0) / (V1 - V0) * CH], 1)
    nk = uv[:, 0] < U0 - .02
    q[nk] = np.stack([NCK[0] + np.clip((uv[nk, 0] - .22) / .32, 0, 1) * NCK[2], NCK[1] + np.clip((uv[nk, 1] - .02) / .2, 0, 1) * NCK[3]], 1)
    inside = (nk[fu].all(1) & (S[fv][:, :, 1].max(1) < eye[1] - .3)) | ~nk[fu].any(1) & ((q[fu] > -1).all((1, 2)) & (q[fu][:, :, 0].max(1) < CW + 1) & (q[fu][:, :, 1].max(1) < CH + 1))
    tri, tru = split(fv[inside], fu[inside])
    return dict(sex=sex, P=P, S=S, eye=eye, mouth=mouth, tri=tri, tru=tru, q=q, young=young, g=g)


def rim_of(tri, near):
    E = {(a, b) for t in tri for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0]))}
    return [(a, b) for a, b in E if (b, a) not in E and near(a)]


def write(h, wide):
    """The arrays of one head: points that move, and what is drawn over them."""
    P, S, tri, tru, q, eye, mouth = (h[k] for k in ('P', 'S', 'tri', 'tru', 'q', 'eye', 'mouth'))
    hair = {}
    for name in wide:
        m, a = pack('proxies/hair_%s.pack' % HAIR[name])
        t, u = split(a['faceVerts'].reshape(-1, 4), a['faceUVs'].reshape(-1, 4))
        hair[name] = (m, a, t, u)
    lip = rim_of(tri, lambda a: np.linalg.norm((S[a] - mouth) * [.6, 1, .5]) < .42)
    crown = S[:SKIN_END, 1] > S[:SKIN_END, 1].max() - .25
    use = [tri.ravel(), EA['refs'].astype(int), SCALE_AT, np.nonzero(crown)[0]]
    for m, a, _, _ in hair.values(): use += [a['refs'].astype(int), [i for s in m['scale'] for i in s[:2]]]
    pts = np.unique(np.concatenate([np.asarray(x, int).ravel() for x in use])); at = np.full(len(P), -1); at[pts] = np.arange(len(pts))
    out, info = {}, {'points': len(pts), 'shapes': [], 'hair': {}, 'mouth': None}
    def put(k, a, t): out[k] = np.asarray(a).astype(t).ravel(); return k
    put('base', P[pts], '<f4')
    def shape(name, d):
        d = d[pts]; i = np.nonzero(np.abs(d).max(1) > 4e-5)[0]      # tenths of a millimetre and less are left out
        n = len(info['shapes']); info['shapes'].append(name); put('s%d_i' % n, i, '<i4'); put('s%d_d' % n, d[i], '<f4')
    for race in RACES:
        for age in ('young', 'old'): shape('%s_%s' % (race, age), full([('macrodetails/%s-%s-%s' % (race, h['g'], age), 1.0)]))
    for k, (a, b) in PAIRS.items(): shape(k + '-', full(a)); shape(k + '+', full(b))
    for k, a in {**SOLO, **MOVES}.items(): shape(k, full(a))
    # a beard and a moustache stand off the skin
    n = np.zeros_like(S); f = np.cross(S[tri[:, 1]] - S[tri[:, 0]], S[tri[:, 2]] - S[tri[:, 0]])
    for k in range(3): np.add.at(n, tri[:, k], f)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    Z = zones(h, S)
    b = n * (Z['beard'] * .062 * sm(.95, 1.7, Z['lips']))[:, None]; b[:, 1] -= Z['beard'] * .05 * sm(Z['chin'] + .25, Z['chin'], S[:, 1])
    shape('_beard', b); shape('_moustache', n * (Z['moustache'] * .034)[:, None])
    # drawn vertices: a point and a place in the picture. Eyes sit at u + 2, the dark of the mouth at u = 4
    seen, vp, vu, ix = {}, [], [], []
    def add(p, u, key):
        if key not in seen: seen[key] = len(vp); vp.append(p); vu.append(u)
        return seen[key]
    top = S[tri].mean(1)[:, 1] >= eye[1] + .98      # under any headwear: left out then
    order = np.argsort(top, kind='stable')
    for t, u in zip(tri[order], tru[order]):
        for a, b_ in zip(t, u): ix.append(add(at[a], q[b_] / [CW, CH], (a, b_)))
    info['covered'] = int((~top).sum()) * 3
    put('weights', W[pts][:, :2], '<f4')
    skin_ix = len(ix)
    dark, middle = [], len(vp) + 2 * len(lip)
    for a, b_ in lip:
        dark += [add(at[b_], (4, 4), ('m', b_)), add(at[a], (4, 4), ('m', a))]
    info['mouth_from'] = min(dark); info['lip'] = len(dark)
    put('mouth', dark, '<i4')
    first = min(dark)
    for name in GROWN if h['sex'] == 'man' else ():
        g = np.zeros(len(vp), '<f4'); g[:first] = deep(h, name, S[pts[np.array(vp[:first])]]); put('grow_' + name, g, '<f4')
    put('v_point', vp, '<i4'); put('v_uv', vu, '<f4'); put('index', ix, '<i4')
    et, eu = split(EA['faceVerts'].reshape(-1, 4).astype(int), EA['faceUVs'].reshape(-1, 4).astype(int)); euv = EA['uvs'].reshape(-1, 2)
    def fitted(name, m, a, t, u, uvs):
        keys, inv = np.unique(np.stack([t.ravel(), u.ravel()], 1), axis=0, return_inverse=True); inv = inv.ravel()
        r = at[a['refs'].reshape(-1, 3).astype(int)]
        put(name + '_ref', r[keys[:, 0]], '<i4'); put(name + '_w', a['weights'].reshape(-1, 3)[keys[:, 0]], '<f4'); put(name + '_off', a['offsets'].reshape(-1, 3)[keys[:, 0]], '<f4')
        put(name + '_uv', np.stack([uvs[keys[:, 1], 0], 1 - uvs[keys[:, 1], 1]], 1), '<f4'); put(name + '_ix', inv, '<i4')
        return [[int(at[i]), int(at[j]), float(d)] for i, j, d in m['scale']]
    info['eyes'] = fitted('eyes', EM, EA, et, eu, euv)
    for name, (m, a, t, u) in hair.items(): info['hair'][name] = fitted('hair_' + name, m, a, t, u, a['uvs'].reshape(-1, 2))
    d = WORK + h['sex'] + '/'; os.makedirs(d, exist_ok=True)
    info['arrays'] = {}
    with open(d + 'data.bin', 'wb') as f:
        for k, a in out.items(): info['arrays'][k] = [f.tell(), len(a), a.dtype.str]; f.write(a.tobytes())
    json.dump(info, open(d + 'data.json', 'w'))
    print(h['sex'], 'points', len(pts), 'drawn', len(vp), 'triangles', skin_ix // 3, 'crown', int(top.sum()), 'hair', {k: len(v[2]) for k, v in hair.items()}, 'bytes', sum(a.nbytes for a in out.values()))


def zones(h, p):
    """Where hair can grow, by place on the average face (0..1 each)."""
    eye, mouth, S = h['eye'], h['mouth'], h['S']
    hv = S[:SKIN_END]; front = hv[(abs(hv[:, 0]) < .08) & (hv[:, 2] > eye[2] - .6)]
    chin = front[(front[:, 1] < mouth[1] - .2) & (front[:, 1] > mouth[1] - .8) & (front[:, 2] > mouth[2] - .45)][:, 1].min()
    x, y, z = abs(p[..., 0]), p[..., 1], p[..., 2]
    lips = np.sqrt((x / .27) ** 2 + ((y - mouth[1] + .022) / .125) ** 2)
    line = mouth[1] + .112 - .40 * np.maximum(x - .13, 0)
    mo = np.exp(-((y - line) / (.060 - .05 * np.clip(x - .1, 0, .3))) ** 4) * (1 - sm(.29, .39, x)) * sm(mouth[2] - .5, mouth[2] - .25, z) * sm(.7, .95, lips) * (1 - sm(mouth[1] + .150, mouth[1] + .190, y))
    mo = mo * (1 - sm(.13, .20, z - (mouth[2] - .9 * x * x)) * (1 - sm(.12, .18, x)) * sm(mouth[1] + .09, mouth[1] + .14, y))
    jaw = chin - .02 + np.clip(eye[2] - .15 - z, 0, 1.2) * .52
    cheek = mouth[1] - .02 + np.clip((mouth[2] - z) / 1.0, 0, 1) * (eye[1] - .12 - mouth[1])
    be = (1 - sm(cheek - .10, cheek + .10, y)) * sm(-.16, .04, y - jaw) * sm(.80, 1.0, lips) * sm(eye[2] - 1.0, eye[2] - .86, z) * (1 - sm(.77, .83, x))
    # not on the ears
    ear = S[np.unique(np.concatenate([tgt('ears/%s-ear-scale-incr' % k)[0] for k in 'lr']))]; core = ear[abs(ear[:, 0]) > np.percentile(abs(ear[:, 0]), 35)]
    r = p.reshape(-1, 3); far = np.ones(len(r)); some = np.nonzero(be.ravel() > .01)[0]
    if len(some): far[some] = np.concatenate([sm(.045, .10, np.sqrt(((c[:, None] - core[None]) ** 2).sum(-1).min(1))) for c in np.array_split(r[some], max(1, len(some) // 4000))])
    be = be * far.reshape(be.shape)
    return dict(beard=be, moustache=mo, chin=chin, lips=lips, jaw=jaw, cheek=cheek)


# --------------------------------------------------------------- the pictures
def place(h):
    """Where on the average face each spot of the picture lies."""
    pos = np.zeros((CH, CW, 3)); hit = np.zeros((CH, CW), bool)
    for t, u in zip(h['tri'], h['tru']):
        a, b, c = h['q'][u]
        x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int) - 1; x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 1
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, CW), min(y1, CH)
        if x1 <= x0 or y1 <= y0: continue
        X, Y = np.meshgrid(np.arange(x0, x1) + .5, np.arange(y0, y1) + .5)
        D = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(D) < 1e-9: continue
        l1 = ((X - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (Y - a[1])) / D
        l2 = ((b[0] - a[0]) * (Y - a[1]) - (X - a[0]) * (b[1] - a[1])) / D
        ok = (l1 > -.15) & (l2 > -.15) & (l1 + l2 < 1.15); S = h['S']
        p = S[t[0]] + l1[..., None] * (S[t[1]] - S[t[0]]) + l2[..., None] * (S[t[2]] - S[t[0]])
        pos[y0:y1, x0:x1][ok] = p[ok]; hit[y0:y1, x0:x1] |= ok
    return pos, hit


SS = 3
def hairs(rng, pos, hit, mask, way, count, long, thick, sink=1.0, standing=False):
    """Single hairs where `mask` allows, combed along way(p). Cover and tone."""
    hh, w = mask.shape
    gy = np.gradient(pos, axis=0); gx = np.gradient(pos, axis=1)
    m = np.where(hit, mask, 0).ravel(); m = np.where(np.linalg.norm(gx, axis=-1).ravel() < .05, m, 0)
    at = rng.choice(len(m), count, p=m / m.sum()); r, c = np.divmod(at, w)
    d = way(pos[r, c]) + rng.normal(0, .16, (count, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True)
    G = np.stack([gx[r, c], gy[r, c]], -1); N = np.einsum('nki,nkj->nij', G, G) + np.eye(2) * 1e-9
    step = np.linalg.solve(N, np.einsum('nki,nk->ni', G, d)[..., None])[..., 0]
    n = np.linalg.norm(step, axis=1, keepdims=True); step *= np.minimum(1, 380 / np.maximum(n, 1e-6))
    L = rng.uniform(*long, count) * (.45 + .55 * m[at])
    cover, tone = Image.new('L', (w * SS, hh * SS)), Image.new('L', (w * SS, hh * SS), 110)
    dc, dt = ImageDraw.Draw(cover), ImageDraw.Draw(tone); high = Image.new('L', (w * SS, hh * SS), 0); dh = ImageDraw.Draw(high)
    x, y = (c + rng.random(count)) * SS, (r + rng.random(count)) * SS; bow = rng.normal(0, .14, count)
    for i in range(count):
        sx, sy = step[i] * L[i] * SS; b = bow[i]
        p = [(x[i], y[i]), (x[i] + sx * .5 - sy * b, y[i] + sy * .5 + sx * b), (x[i] + sx, y[i] + sy)]
        a = int(255 * sink * rng.uniform(.6, 1)); t = int(255 * (.10 + .85 * rng.beta(1.1, 1.3)))
        dc.line(p[:2], a, thick); dc.line(p[1:], int(a * .75), max(thick - 1, 1)); dt.line(p, t, thick + 1)
        if standing: dh.line(p, int(255 * (.25 + .75 * ((i * .6180339887) % 1))), thick + 1)
    f = lambda k: np.asarray(k.resize((w, hh), Image.BOX)).astype(float) / 255
    return (f(cover), f(tone), f(high)) if standing else (f(cover), f(tone))


side = lambda p: np.sign(p[:, :1])
down = lambda p: np.concatenate([side(p) * .18, np.full((len(p), 1), -1.0), np.full((len(p), 1), .12)], 1)
out_ = lambda p: np.concatenate([side(p), np.full((len(p), 1), -.55) - np.clip(np.abs(p[:, :1]) - .12, 0, .3) * 2, np.zeros((len(p), 1))], 1)
arch_ = lambda p: np.concatenate([side(p), .9 - np.clip(np.abs(p[:, :1]) - .08, 0, .6) * 3.0, np.zeros((len(p), 1))], 1)
# where the layers' pictures are cut from the whole (x0, y0, x1, y1); FaceKit has the same
BEARD_AT, BROW_AT, MARK_AT = (40, 332, 768, 1368), (344, 488, 440, 980), (352, 484, 568, 968)
def save(name, *ch, q=90):
    a = np.stack([np.clip(c, 0, 1) for c in ch], -1); Image.fromarray((a * 255 + .5).astype('u1')).save(OUT + name + '.webp', quality=q, method=6)
def lay(under, cover, tone, root):      # hairs over the shadow of their roots
    a = np.clip(root, 0, 1); c = a + cover * (1 - a)
    return c, np.where(c > 1e-3, (a * .30 * (1 - cover) + cover * tone) / np.maximum(a * (1 - cover) + cover, 1e-3), .4)


def layers(h):
    pos, hit = place(h); Z = zones(h, pos); eye, mouth = h['eye'], h['mouth']
    x, y, z = abs(pos[..., 0]), pos[..., 1], pos[..., 2]; hitf = hit.astype(float)
    be, mo = Z['beard'] * hitf, Z['moustache'] * hitf
    rng = np.random.default_rng(11)
    chin = np.exp(-(x / .30) ** 4) * (1 - sm(mouth[1] - .13, mouth[1] - .06, y))
    soul = np.exp(-(x / .10) ** 2) * (1 - sm(mouth[1] - .13, mouth[1] - .09, y))
    around = np.exp(-((x - .33) / .075) ** 2) * (1 - sm(mouth[1] + .06, mouth[1] + .12, y)) * sm(Z['chin'] - .05, Z['chin'] + .1, y)
    edge = (1 - sm(.0, .20, y - Z['jaw'])) + sm(eye[2] - .72, eye[2] - .86, z) * .9
    loose = (1 - sm(Z['cheek'] + .15, Z['cheek'] + .3, y)) * sm(eye[2] - 1.02, eye[2] - .92, z) * sm(.72, .95, Z['lips'])      # no hair on the lips, and none strays round to the neck's back
    solid = sm(.02, .95, be) ** 1.4; lip = sm(.30, .95, mo)
    # name: [(zone, hairs, length, thickness, roots' shadow, way)]
    STY = {
        'stubble': [(np.maximum(be, mo * .9), 9000, (.015, .035), 1, .16, down)],
        'heavy_stubble': [(np.maximum(be, mo), 26000, (.025, .05), 1, .42, down)],
        'moustache': [(lip, 6500, (.07, .14), 2, .75, out_)],
        'thick_moustache': [(np.clip(sm(.10, .55, mo) * 1.0, 0, 1), 11000, (.10, .18), 2, .92, out_)],
        'moustache_stubble': [(be, 15000, (.02, .04), 1, .28, down), (lip, 7000, (.07, .14), 2, .8, out_)],
        'goatee': [(np.clip(be * (chin + around) * 1.2, 0, 1), 9000, (.08, .16), 2, .85, down), (lip, 6500, (.07, .13), 2, .8, out_)],
        'short_beard': [(solid, 26000, (.04, .09), 2, .70, down), (lip, 6000, (.06, .11), 2, .72, out_)],
        'full_beard': [(solid, 26000, (.10, .20), 2, .92, down), (lip, 8000, (.08, .15), 2, .9, out_)],
        'chin_strap': [(np.clip(solid * edge, 0, 1), 14000, (.05, .10), 2, .75, down), (soul, 700, (.05, .08), 2, .6, down)],
    }
    rect = BEARD_AT; cut = lambda a: a[rect[1]:rect[3], rect[0]:rect[2]]
    for name, parts in STY.items():
        C, Tn = np.zeros((CH, CW)), np.full((CH, CW), .4)
        for zone, count, long, thick, root, way in parts:
            cov, tone = hairs(rng, pos, hit, np.clip(zone, 0, 1), way, count, long, thick, .85 if thick == 1 else 1.0)
            c, t = lay(None, cov * loose, tone, zone * root)
            n = c + C * (1 - c); Tn = np.where(n > 1e-3, (t * c + Tn * C * (1 - c)) / np.maximum(n, 1e-3), Tn); C = n
        save('beard_' + name, cut(C * hitf), cut(Tn), cut(np.zeros_like(C)))
    # brows: inner end, outer end, height, arch, thickness, taper, angle
    BRO = {
        'straight': (.12, .555, .185, .012, .05, .55, .02), 'arched': (.13, .575, .175, .06, .04, .65, .06), 'thick': (.115, .575, .19, .03, .056, .55, .04),
        'thin': (.14, .555, .185, .05, .024, .6, .05), 'bushy': (.1, .595, .19, .02, .064, .4, .0), 'sharp': (.11, .595, .165, .03, .054, .75, .13), 'soft': (.14, .535, .19, .035, .046, .45, .0),
    }
    zone = {}
    for name, (a, b, up, arch, fat, taper, tilt) in BRO.items():
        t = np.clip((x - a) / (b - a), 0, 1); mid = eye[1] + up + arch * np.sin(np.minimum(t / .68, 1) * np.pi / 2) - (arch * 1.5 + .03) * np.clip((t - .68) / .32, 0, 1) ** 1.4 + tilt * (np.minimum(t, .7) - .3)
        wide = fat * (.86 + .14 * np.sin(np.minimum(t * 2, 1) * np.pi / 2)) * (1 - taper * np.clip((t - .45) / .55, 0, 1))
        zone[name] = np.exp(-(np.abs(y - mid) / wide) ** 3.2) * sm(a - .035, a + .05, x) * (1 - sm(b - .06, b + .02, x)) * sm(eye[2] - .55, eye[2] - .2, z) * hitf
    rect2 = BROW_AT; cut2 = lambda a: a[rect2[1]:rect2[3], rect2[0]:rect2[2]]
    for name, m in zone.items():
        fat = BRO[name][4]; cov, tone = hairs(rng, pos, hit, sm(.12, .8, m), arch_, int(42000 * fat), (.05, .095), 2, .95)
        c, t = lay(None, cov, tone, m * (.50 + 3.0 * fat)); save('brow_' + name, cut2(c * hitf), cut2(t), cut2(np.zeros_like(c)))
    half = lambda a: np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype('u1')).resize((CW // 2, CH // 2), Image.BOX)) / 255
    # marks: freckles, a scar on the cheek, a scar through the brow
    fre = np.zeros((CH, CW)); m = np.exp(-((x - .26) / .26) ** 2 - ((y - (eye[1] - .30)) / .15) ** 2) * sm(eye[2] - .6, eye[2] - .2, z) * hitf
    pick = rng.choice(CH * CW, 420, p=(m / m.sum()).ravel()); img = Image.new('L', (CW * 2, CH * 2)); d = ImageDraw.Draw(img)
    for i in pick:
        r_, c_ = divmod(i, CW); s = rng.uniform(1.6, 4.2); d.ellipse([c_ * 2 - s, r_ * 2 - s, c_ * 2 + s, r_ * 2 + s], int(rng.uniform(70, 200)))
    fre = np.asarray(img.filter(ImageFilter.GaussianBlur(1.0)).resize((CW, CH), Image.BOX)) / 255.
    sx = pos[..., 0]
    def cut_line(x0, y0, x1, y1, w):
        t = np.clip(((sx - x0) * (x1 - x0) + (y - y0) * (y1 - y0)) / ((x1 - x0) ** 2 + (y1 - y0) ** 2), 0, 1); wob = .010 * np.sin(t * 9) + .006 * np.sin(t * 23)
        dd = np.hypot(sx - x0 - t * (x1 - x0) + wob, y - y0 - t * (y1 - y0)); return np.exp(-(dd / (w * (.35 + .65 * np.sin(np.pi * np.clip(t, .04, .96))))) ** 2) * sm(eye[2] - .9, eye[2] - .5, z) * hitf
    cheek = cut_line(.52, eye[1] - .22, .36, mouth[1] - .02, .020); brow = np.maximum(cut_line(-.27, eye[1] + .36, -.36, eye[1] + .10, .018), cut_line(-.375, eye[1] - .10, -.40, eye[1] - .27, .016))
    rect3 = MARK_AT; save('marks', *[a[rect3[1]:rect3[3], rect3[0]:rect3[2]] for a in (fre, cheek, brow)])
    # how rough: brow, nose and lips shine a little
    nose = h['S'][:SKIN_END]; nose = nose[(abs(nose[:, 0]) < .1) & (nose[:, 1] < eye[1]) & (nose[:, 1] > mouth[1])]; nose = nose[nose[:, 2].argmax()]
    spot = lambda px, py, rx, ry: np.exp(-(((x - px) / rx) ** 2 + ((y - py) / ry) ** 2)) * sm(eye[2] - .9, eye[2] - .4, z)
    oil = np.maximum.reduce([spot(0, nose[1] + .1, .13, .25), .8 * spot(0, eye[1] + .45, .35, .16), .6 * spot(.38, eye[1] - .28, .16, .10), .5 * spot(0, Z['chin'] + .1, .15, .1)])
    lipz = (1 - sm(.75, 1.0, Z['lips'])) * sm(mouth[2] - .4, mouth[2] - .2, z)
    save('rough', *[half(.62 - .11 * oil - .14 * lipz)] * 3)
    return pos, hit, Z


def over(h, name):
    """Points of a hairstyle where it hangs on the average head, close to the skull."""
    m, a = pack('proxies/hair_%s.pack' % HAIR[name]); S = h['S']
    size = np.array([abs(S[i][k] - S[j][k]) / d for k, (i, j, d) in enumerate(m['scale'])])
    v = (S[a['refs'].reshape(-1, 3).astype(int)] * a['weights'].reshape(-1, 3)[..., None]).sum(1) + a['offsets'].reshape(-1, 3) * size
    t, u = split(a['faceVerts'].reshape(-1, 4).astype(int), a['faceUVs'].reshape(-1, 4).astype(int)); uv = a['uvs'].reshape(-1, 2)
    alpha = np.asarray(Image.open(A + 'textures/hair_%s.png' % HAIR[name]).convert('RGBA').resize((1024, 1024), Image.LANCZOS))[..., 3] / 255
    rng = np.random.default_rng(3); b = rng.dirichlet((1, 1, 1), 40)
    p = np.einsum('kc,tcj->tkj', b, v[t]).reshape(-1, 3); q = np.einsum('kc,tcj->tkj', b, uv[u]).reshape(-1, 2)
    on = alpha[np.clip(((1 - q[:, 1]) * 1024).astype(int), 0, 1023), np.clip((q[:, 0] * 1024).astype(int), 0, 1023)] > .42
    return p[on]


def ear_of(h):
    e = h['S'][np.unique(np.concatenate([tgt('ears/%s-ear-scale-incr' % k)[0] for k in 'lr']))]; d = e - h['eye'] * [0, 1, 1]
    e = e[(abs(d[:, 0]) > .70) & (d[:, 1] > -.45) & (d[:, 1] < .14) & (d[:, 2] < -.45) & (d[:, 2] > -1.1)]
    return e


def off_ears(h, pos, hit):
    """0 on the ears, 1 a little beside them."""
    near = np.zeros((CH, CW), bool); near[hit] = cKDTree(ear_of(h)).query(pos[hit])[0] < .034
    d = pos - h['eye'] * [0, 1, 1]; near &= d[..., 1] < .13 - 1.1 * np.maximum(-.74 - d[..., 2], 0)
    near = binary_opening(binary_closing(np.pad(near, 20), iterations=12), iterations=5)[20:-20, 20:-20]
    return 1 - np.clip(gaussian_filter(near.astype(float), 1.6), 0, 1)


def roots(man, woman):
    """Hair on the skull itself, drawn hair by hair (cover, how light each is):
    cut close, receding, drawn back under a scarf, and under every hairstyle,
    reaching a little beyond its edge so that no style ends like a cap."""
    jobs = [(man, n) for n in ('', 'receding', 'short', 'curly', 'swept')] + [(woman, n) for n in ('scarf', 'bun', 'ponytail', 'bob', 'fringe', 'braid', 'long')]
    with multiprocessing.get_context('fork').Pool(4) as pool: pool.starmap(root, jobs, 1)


def within(h, name, p):
    """How far inside the hairline of a short style points are (dm, below 0
    outside): over the brow, before the ear and at the nape, corners rounded."""
    eye = h['eye']; x, y, z = abs(p[..., 0]), p[..., 1], p[..., 2]
    smooth = lambda a, b, k: .5 * (a + b + np.sqrt((a - b) ** 2 + k * k))
    least = lambda a, b, k: .5 * (a + b - np.sqrt((a - b) ** 2 + k * k))
    temple = np.exp(-((x - .43) / .17) ** 2)
    line = lambda up, deep: y - (eye[1] + up + deep * temple - .32 * sm(.50, .72, x))
    her = name == 'scarf'      # a woman's: no whiskers before the ear
    sides = .05 + least((eye[2] - (.50 if her else .37) - .09 * (1 - sm(eye[1] - .1, eye[1] + .5, y))) - z, y - (eye[1] - (.0 if her else .24)), .08)
    nape = least(eye[2] - 1.22 - z, y - (eye[1] - .62), .12)
    rest = smooth(sides, nape, .10)
    if name == 'receding': front = least(line(.62, 0), (eye[2] - .98 + .25 * sm(eye[1] + .9, eye[1] + .3, y)) - z - .55 * sm(eye[1] + .75, eye[1] + 1.25, y), .1)
    else: front = line(*{'': (.66, .04), 'scarf': (.60, .02), 'short': (.60, .02), 'curly': (.62, .0), 'swept': (.66, .10)}[name])
    return smooth(front, rest, .22 if name not in ('receding', 'scarf') else .16)


def deep(h, name, p):
    """How deep a grown style is at points of the head: nothing at its edge."""
    top, side_, nape = GROWN[name]; eye = h['eye']; y, z = p[..., 1], p[..., 2]
    up = sm(eye[1] + .45, eye[1] + 1.05, y); low = 1 - sm(eye[1] - .45, eye[1] + .10, y)
    d = side_ * (1 - up) + top * up; d = d * (1 - low) + nape * low
    if name == 'short': d = d * (1 + .25 * sm(eye[2] - 1.1, eye[2] - .4, z) * up)
    if name == 'curly': d = d * (1 + .28 * np.sin(p[..., 0] * 13 + p[..., 1] * 7) * np.sin(p[..., 2] * 12 - p[..., 1] * 9))
    return d * sm(.02, .30 if name != 'swept' else .22, within(h, name, p)) * off_ears_at(h, p)


def off_ears_at(h, p):
    e = ear_of(h); return sm(.03, .16, cKDTree(e).query(p.reshape(-1, 3))[0]).reshape(p.shape[:-1])


def root(h, name):
    pos, hit = place(h); eye = h['eye']; y, z = pos[..., 1], pos[..., 2]
    top = h['S'][:SKIN_END, 1].max(); crown = np.array([.05, top + .1, eye[2] - 1.25]); knot = np.array([0, eye[1] + .35, eye[2] - 2.2])
    away = lambda p: (p - crown) / np.linalg.norm(p - crown, axis=1, keepdims=True) + [0, -.25, 0]
    back = lambda p: (knot - p) / np.linalg.norm(knot - p, axis=1, keepdims=True)
    rng = np.random.default_rng(zlib.crc32(name.encode()))
    curl = lambda p: away(p) * .5 + np.stack([np.sin(p[:, 1] * 23 + p[:, 2] * 9), np.sin(p[:, 2] * 27 + p[:, 0] * 11), np.sin(p[:, 0] * 25 + p[:, 1] * 13)], 1)
    soft = lambda r: (lambda n: (n - n.mean()) / n.std())(gaussian_filter(rng.standard_normal((CH, CW)), r))
    wild = .5 * soft(5) + .5 * soft(1.6)
    clear = off_ears(h, pos, hit)
    way, count, long, thick = away, 62000, (.05, .09), 2
    if name in ('', 'receding', 'scarf') or name in GROWN:
        m = sm(-.09, .20, within(h, name, pos) + .022 * wild) ** 1.3
        if name in ('scarf', 'swept'): way, long = back, (.12, .22)
        elif name == 'short': long = (.12, .22)
        elif name == 'curly': way, long = curl, (.08, .15)
    else:
        p = over(h, name); d, i = cKDTree(pos[hit]).query(p); near = d < .22
        if name in ('bob', 'fringe', 'long', 'braid'): near &= p[:, 1] > eye[1] + .1
        on = np.zeros((CH, CW), bool); q = pos[hit]; on[hit] = cKDTree(q[np.unique(i[near])]).query(q)[0] < .035
        on = binary_fill_holes(binary_closing(np.pad(on, 16), iterations=14))[16:-16, 16:-16] & hit
        far = np.zeros((CH, CW)); far[hit] = cKDTree(pos[on]).query(q)[0]
        m = (1 - sm(-.01, .05 if name in ('bob', 'fringe', 'long', 'braid') else .15, far + .013 * wild)) ** 1.4; m = np.maximum(m, sm(-.02, .10, np.minimum(eye[2] - 1.22 - z, y - (eye[1] - .62))))
        way, long = back, (.09, .16)
        if name in ('bob', 'fringe', 'long', 'braid'): m = m * sm(eye[1] + .05, eye[1] + .25, y + .4 * (z < eye[2] - 1))
    m = m * clear * hit
    cov, tone, tall = hairs(rng, pos, hit, m, way, count, long, thick, .95, True)
    close = name in ('', 'receding')
    c, t = lay(None, cov, tone, sm(.20, .9, m) * (.80 if close else .96)); c = sm(.04, .86, c) if close or name in GROWN else sm(.08, .80, c)
    # cover, how light, and for grown hair how tall each hair stands
    save('scalp' + ('_' + name if name else ''), c, t, tall * cov if name in GROWN else np.zeros_like(c)); print('roots', name or 'cropped')


SKINS = {'man': {'young': 'young_caucasian_male', 'fresh': 'young_caucasian_male2', 'grown': 'middleage_caucasian_male', 'old': 'old_caucasian_male'},
         'woman': {'young': 'young_caucasian_female', 'fresh': 'young_caucasian_female2', 'grown': 'middleage_caucasian_female', 'old': 'old_caucasian_female'}}
MEAN = .30      # the skin's middle tone in every picture (linear); the game multiplies a person's own tone in
lin = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
srgb = lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * np.maximum(c, 1e-9) ** (1 / 2.4) - .055)


def skins(h):
    pos, hit = place(h); Z = zones(h, pos); eye, mouth = h['eye'], h['mouth']; fem = h['sex'] == 'woman'
    x, y, z = abs(pos[..., 0]), pos[..., 1], pos[..., 2]
    S = h['S']; f = S[:SKIN_END]; nose = f[(abs(f[:, 0]) < .1) & (f[:, 1] < eye[1]) & (f[:, 1] > mouth[1])]; nose = nose[nose[:, 2].argmax()]
    spot = lambda px, py, rx, ry: np.exp(-(((x - px) / rx) ** 2 + ((y - py) / ry) ** 2)) * sm(eye[2] - .9, eye[2] - .4, z)
    # the lids' edge, dark with lashes, the upper one more
    J = lambda n: S[M['joints'][n]].mean(0); ball = abs(J('eye.L____head')[0])
    lids = np.array([S[a] for a, _ in rim_of(h['tri'], lambda a: np.hypot(abs(S[a, 0]) - ball, S[a, 1] - eye[1]) < .24 and S[a, 2] > eye[2] - .5)])
    near = np.nonzero(hit & (np.hypot(x - ball, y - eye[1]) < .34) & (z > eye[2] - .5)); lash = np.zeros((CH, CW))
    if len(lids):
        d2 = ((pos[near][:, None] - lids[None]) ** 2).sum(-1).min(1); up = sm(eye[1] - .05, eye[1] + .03, pos[near][:, 1])
        lash[near] = np.exp(-d2 / (.020 + (.018 if fem else .010) * up) ** 2) * (.45 + .5 * up)
    print(h['sex'], 'lid edge', len(lids))
    for name, file in SKINS[h['sex']].items():
        im = Image.open(A + 'textures/skin_%s_bare.jpg' % file).convert('RGB'); s = im.size[0]
        c = np.asarray(im.crop((int(U0 * s), int(V0 * s), int(U1 * s), int(V1 * s))).resize((CW, CH), Image.LANCZOS)).astype(float) / 255
        c = c.copy(); n = im.crop((int(.22 * s), int(.02 * s), int(.54 * s), int(.22 * s))).resize((NCK[2] + 12, NCK[3] + 8))
        c[NCK[1] - 6:NCK[1] + NCK[3] + 2, 0:NCK[2] + 12] = np.asarray(n).astype(float) / 255
        c = lin(c); face = hit & (np.abs(y - (eye[1] - .35)) < .12) & (x > .25) & (x < .5) & (z > eye[2] - .5); mid = c[face].mean(0)
        c = c / mid      # 1 on the cheek
        # neck and skull brought to the face's own tone, softly
        soft = lambda a, r: np.stack([np.asarray(Image.fromarray(gaussian_filter(np.asarray(Image.fromarray(a[..., k].astype('f4')).resize((CW // 4, CH // 4), Image.BOX)), r)).resize((CW, CH), Image.BILINEAR)) for k in range(3)], -1)
        w = np.where(hit, 1.0, 0)[..., None]; low = soft(c * w, 14) / np.maximum(soft(np.repeat(w, 3, -1), 14), 1e-3)
        off = np.clip(np.maximum(sm(eye[1] - .95, eye[1] - 1.2, y), np.maximum(sm(eye[1] + .55, eye[1] + .8, y), 1 - sm(eye[2] - 1.15, eye[2] - .85, z))), 0, 1)[..., None] * w
        c = c * (1 - off) + (c / np.maximum(low, .05) * .97) * off
        # the photograph's own cut hair behind the ears goes
        ruff = (sm(-(eye[2] - .72), -(eye[2] - .84), -z) * off_ears(h, pos, hit))[..., None]; c = c * (1 - ruff) + np.maximum(c, .97 - .06 * (1 - np.clip(c, 0, 1))) * ruff
        blood = .50 * spot(.42, eye[1] - .42, .22, .20) + .55 * spot(0, nose[1], .16, .15) + .35 * sm(.72, .82, x) * (y > eye[1] - .7) * (y < eye[1] + .4)
        c *= 1 - blood[..., None] * np.array([.02, .20, .20])
        hollow = .30 * spot(ball - .20, eye[1] + .05, .09, .10) + .16 * spot(ball, eye[1] + .14, .22, .06) + .16 * spot(ball, eye[1] - .17, .20, .06)
        c *= 1 - hollow[..., None] * np.array([.8, .95, .95])
        lp = ((1 - sm(.86, 1.02, Z['lips'])) * sm(mouth[2] - .4, mouth[2] - .2, z))[..., None]
        c = c * (1 - lp) + c * (np.array([.88, .80, .80]) if fem else np.array([.80, .84, .82])) * lp      # a man's lips less pink
        c *= 1 - lash[..., None] * (.92 if fem else .80)
        c = np.where(hit[..., None], c, 1.0) * MEAN
        Image.fromarray((np.clip(srgb(np.clip(c, 0, 1)), 0, 1) * 255 + .5).astype('u1')).save(OUT + 'skin_%s_%s.webp' % (h['sex'], name), quality=91, method=6)
        # relief read from the photograph's own shading, and pores
        L = Image.fromarray((np.clip(srgb(np.clip(c, 0, 1)).mean(-1), 0, 1) * 255).astype('u1')); k = CW / 512
        g = np.asarray(L.filter(ImageFilter.GaussianBlur(.8 * k))).astype(float) - np.asarray(L.filter(ImageFilter.GaussianBlur(7 * k))).astype(float)
        rng = np.random.default_rng(9); r = Image.fromarray((rng.random((CH, CW)) * 255).astype('u1'))
        pits = np.asarray(r.filter(ImageFilter.GaussianBlur(.9 * k))).astype(float) - np.asarray(r.filter(ImageFilter.GaussianBlur(2.2 * k))).astype(float); pits = np.minimum(pits, 4) / pits.std()
        g = np.where(lash > .05, g * (1 - np.clip(lash * 2, 0, 1)), g)
        gy, gx = np.gradient((np.clip(g, -26, 26) * (1.25 if name == 'old' else 1.0) + 2.0 * pits) / 255); e = 5.0 * k
        n = np.stack([-gx * e, gy * e, np.ones_like(gx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True); n = np.where(hit[..., None], n, [0, 0, 1.])
        Image.fromarray(((n * .5 + .5) * 255 + .5).astype('u1')).save(OUT + 'relief_%s_%s.webp' % (h['sex'], name), quality=86, method=6)


def eyes_picture():
    """Whites, pupil and rim; the iris' pattern in alpha's place (blue), its place in green."""
    e = np.asarray(Image.open(A + 'textures/eyes_brown.png').convert('RGB')).astype(float) / 255
    es = e.shape[0] / 500; white, where, pat = np.zeros(e.shape[:2]), np.zeros(e.shape[:2]), np.zeros(e.shape[:2])
    l_ = e[..., :2].max(-1); white += np.clip(e.mean(-1), 0, 1)
    for ex, ey in ((145, 355), (353, 149)):
        yy, xx = np.mgrid[0:e.shape[0], 0:e.shape[1]] / es; q = np.hypot(xx - ex, yy - ey)
        iris = (1 - sm(54, 58, q)); pupil = 1 - sm(18, 21, q)
        tone = (.55 + 1.4 * np.clip(l_ / .5, 0, 1)) * (1 - .66 * sm(43, 55, q)) * (1 + .40 * (1 - sm(22, 38, q))) * (1 - pupil)
        where = np.maximum(where, iris); pat = np.where(iris > 0, tone / 2.6, pat)
        ball = (q < 150) & (iris < 1); white[ball] *= (1 - .22 * sm(60, 140, q))[ball]
    a = np.stack([white, where, pat], -1); Image.fromarray((np.clip(a, 0, 1) * 255).astype('u1')).resize((512, 512), Image.LANCZOS).save(OUT + 'eyes.webp', quality=92, method=6)


def hair_pictures(names):
    for n in names:
        im = Image.open(A + 'textures/hair_%s.png' % HAIR[n]).convert('RGBA').resize((1024, 1024), Image.LANCZOS); a = np.asarray(im).astype(float) / 255
        # The light painted into the pictures is evened out: only the strands stay, about one middle.
        L = np.log(lin(a[..., :3]).mean(-1) + .02); s = a[..., 3] > .5; w = s.astype(float); wide = lambda x, r: gaussian_filter(x * w, r) / np.maximum(gaussian_filter(w, r), 1e-4)
        low = wide(L, 26); fine = np.clip(L - low, -1.1, .7); slow = np.clip(wide(L, 60) - np.median(L[s]), -.8, .8)
        g = srgb(np.where(s, np.clip(.30 * np.exp(.9 * fine + .22 * slow), 0, 1), .30)); o = np.stack([g, g, g, a[..., 3]], -1)
        Image.fromarray((np.clip(o, 0, 1) * 255).astype('u1')).save(OUT + 'hair_%s.webp' % n, quality=86, alpha_quality=90, method=6)


if __name__ == '__main__':
    only = sys.argv[4].split(',') if len(sys.argv) > 4 else ['data', 'layers', 'roots', 'skins', 'hair']
    man, woman = head('man'), head('woman')
    MEN, WOMEN = ('bun', 'ponytail'), ('bob', 'fringe', 'ponytail', 'bun', 'braid', 'long', 'swept', 'short')      # a woman's short hair is longer than a man's
    if 'data' in only: write(man, MEN); write(woman, WOMEN)
    if 'layers' in only: layers(man)
    if 'roots' in only: roots(man, woman)
    if 'skins' in only: skins(man); skins(woman)
    if 'hair' in only: eyes_picture(); hair_pictures(HAIR)
