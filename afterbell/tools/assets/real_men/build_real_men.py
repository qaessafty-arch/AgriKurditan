"""Rojan's men, from the Microsoft Rocketbox Avatar Library (MIT, Copyright (c)
2020 Microsoft), dressed for this game and hung on its skeleton.
  python3 build_real_men.py RAW_DIR TEX_DIR UAL1_Standard.glb OUT_DIR
RAW_DIR: people read by dump_rocketbox.py. TEX_DIR/<person>/*.png: their textures.

Theirs: five men's heads, one man's hands, one's work jacket and shirt, one's
boots, plain magazine pouches and field cap. Badges, name tapes, flags and
camouflage are left out: that cloth is coloured anew. The full gathered trousers,
the sash and the straps are made here (wound_cloth.py).
Cloth is stored without its dye; player/real_men.gd dyes it.
"""
import glob, json, os, struct, sys
import numpy as np
from PIL import Image
from rocketbox_rig import Rig, BONES, game_bone, unit
import wound_cloth as W
RAW, TEX, UAL, OUT = sys.argv[1:5]; os.makedirs(OUT, exist_ok=True)
rig = Rig(UAL); K = 1.01; SIZE = 2048; TAU = 2 * np.pi
HEADS = {'hero': 'Police_Male_07', 'bearded': 'Gardener_Male_01', 'young': 'Male_Adult_20', 'adult': 'Business_Male_06', 'elder': 'Medical_Male_03'}
SH, MI, GA, CA = 'Wood_Male_01', 'Military_Male_01', 'Gardener_Male_01', 'Military_Male_02'
people = {}
his = np.load(f'{RAW}/{GA}.npz'); rig.measure(his['bones'], his['head'] * K)      # all the library's men share one set of bones
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def person(n):
    if n not in people:
        d = dict(np.load(f'{RAW}/{n}.npz')); d['hang'] = rig.hang(d['bones'], d['head'], K); d['co'] = d['co'] * K
        G = np.zeros((len(d['W']), len(BONES)), 'f4')
        for i, b in enumerate(d['names']): G[:, BONES.index(game_bone(str(b)))] += d['W'][:, i]
        d['G'] = G; people[n] = d
    return people[n]


def pic(n, which):
    f = [p for p in glob.glob(f'{TEX}/{n}/*_{which}*.png')]
    im = Image.open(sorted(f)[0]).convert('RGB').resize((SIZE, SIZE), Image.LANCZOS) if f else None
    return np.asarray(im, 'f4') / 255 if im else None


class Atlas:
    """Pieces of pictures packed on one sheet."""
    def __init__(self): self.boxes = []; self.col = np.full((SIZE, SIZE, 3), .5, 'f4'); self.nor = np.tile(np.array([.5, .5, 1], 'f4'), (SIZE, SIZE, 1)); self.rough = np.full((SIZE, SIZE), .9, 'f4')
    def want(self, w, h): self.boxes.append([w, h]); return len(self.boxes) - 1
    def pack(self):
        """As large as they fit, each as low as it goes (a skyline of 4-pixel steps)."""
        whole = [list(b) for b in self.boxes]
        for f in np.arange(1, .5, -.02):
            self.boxes = [[max(4, int(w * f) // 4 * 4), max(4, int(h * f) // 4 * 4)] for w, h in whole]; sky = np.zeros(SIZE // 4, int); self.at = {}
            for i in sorted(range(len(whole)), key=lambda i: -self.boxes[i][1]):
                w, h = self.boxes[i]; n = w // 4; tops = np.lib.stride_tricks.sliding_window_view(sky, n).max(1); x = int(tops.argmin()); y = int(tops[x]); self.at[i] = (x * 4, y); sky[x:x + n] = y + h
            if sky.max() <= SIZE: print('pictures at %.2f of their size' % f); return
        raise SystemExit('the sheet is too small')
    def put(self, i, col, nor, rough):
        x, y = self.at[i]; w, h = self.boxes[i]; s = np.s_[y:y + h, x:x + w]; self.col[s] = col; self.nor[s] = nor; self.rough[s] = rough


def tris_in(d, mat, boxes, y=(-9, 9), but=()):
    """Triangles whose corners all lie in one of the boxes of the picture."""
    uv = d['uv'][d['tri']]; ok = np.zeros(len(d['tri']), bool)
    for u0, u1, v0, v1 in boxes: ok |= ((uv[..., 0] >= u0 - .002) & (uv[..., 0] <= u1 + .002) & (uv[..., 1] >= v0 - .002) & (uv[..., 1] <= v1 + .002)).all(1)
    for u0, u1, v0, v1 in but:      # whole pieces left out
        L = islands(d)
        for i in np.unique(L[ok & (d['mat'] == mat)]):
            q = uv[(L == i) & (d['mat'] == mat)].reshape(-1, 2)
            if q[:, 0].min() >= u0 and q[:, 0].max() <= u1 and q[:, 1].min() >= v0 and q[:, 1].max() <= v1: ok &= L != i
    h = d['co'][d['tri']][..., 1]
    return d['tri'][ok & (d['mat'] == mat) & (h.min(1) >= y[0]) & (h.max(1) <= y[1])]


def islands(d):
    """Which piece of the picture each triangle belongs to."""
    if 'isl' not in d:
        _, k = np.unique(np.column_stack([d['vi'], (d['uv'] * 9999).round()]).astype(int), axis=0, return_inverse=True); k = k.ravel()[d['tri']]; lab = np.arange(k.max() + 1)
        while True:
            m = lab[k].min(1); new = lab.copy()
            for c in range(3): np.minimum.at(new, k[:, c], m)
            if (new == lab).all(): break
            lab = new
        d['isl'] = lab[k[:, 0]]
    return d['isl']


def without(d, t, at):
    """Drops whole pieces of cloth or gear whose middle lies in one of these boxes of the room (x, y, z spans)."""
    v = d['vi'][t]; lab = np.arange(v.max() + 1)
    while True:
        m = lab[v].min(1); new = lab.copy()
        for c in range(3): np.minimum.at(new, v[:, c], m)
        if (new == lab).all(): break
        lab = new
    L = lab[v[:, 0]]; keep = np.ones(len(t), bool)
    for i in np.unique(L):
        p = d['co'][t[L == i]].reshape(-1, 3) / K; c = (p.min(0) + p.max(0)) / 2; print('   piece %4d triangles, middle %s, size %s' % ((L == i).sum(), c.round(2), np.ptp(p, 0).round(2)))
        if any(x[0] <= c[0] <= x[1] and x[2] <= c[1] <= x[3] and x[4] <= c[2] <= x[5] for x in at): keep[L == i] = False
    return t[keep]


def height_of(nm):
    """The relief behind a normal map (Frankot-Chellappa)."""
    n = nm * 2 - 1; p = -n[..., 0] / np.maximum(n[..., 2], .2); q = n[..., 1] / np.maximum(n[..., 2], .2); fy, fx = np.meshgrid(np.fft.fftfreq(len(p)), np.fft.fftfreq(p.shape[1]), indexing='ij')
    d = fx ** 2 + fy ** 2; d[0, 0] = 1; z = (-1j * fx * np.fft.fft2(p) - 1j * fy * np.fft.fft2(q)) / d / (2 * np.pi); z[0, 0] = 0
    return np.real(np.fft.ifft2(z))


grain = np.random.default_rng(3).normal(0, 1, (SIZE, SIZE)).astype('f4')
grain = .5 * grain + .5 * (np.roll(grain, 1, 0) + np.roll(grain, 1, 1)); 


def lum(c): return (c * [.3, .59, .11]).sum(-1)


def plain(col, nor, how):
    """Cloth without its own dye: 'photo' keeps the picture's light and dark, 'fold' takes it from the relief (camouflage goes)."""
    h, w = col.shape[:2]
    if how == 'fold' and h < 160: L = np.ones((h, w), 'f4')      # the name tape, blank
    elif how == 'photo':
        L = lum(col); L = L / np.percentile(L, 60); L = np.clip(L, .2, 1.18) ** .85
    else:
        z = height_of(nor); z = z - W.blur(z, 24, 24); z /= z.std() * 3 + 1e-9
        P = lum(col); P = P / np.median(P); edge = np.clip(P - W.blur(P, 5, 5), -.3, .1)      # seams and stitches stay a little
        L = 1 + .22 * np.clip(z, -1.6, 1) + .15 * edge
    return np.clip(.62 * L * (1 + .035 * grain[:h, :w]), 0, 1)[..., None] * np.ones(3)


parts = {}      # name: dict(v, n, uv, bones, weights, binds)
sheet = {'cloth': Atlas()}; waiting = []; placed = {}      # pictures two parts share are packed once


def take(part, sh, who, mat, tex, boxes, how=None, y=(-9, 9), shape=None, shrink=1., tint=None, but=(), away=()):
    d = person(who); t = tris_in(d, mat, boxes, y, but); t = without(d, t, away) if away else t; assert len(t), (part, boxes)
    use = np.unique(t); at = np.full(len(d['co']), -1); at[use] = np.arange(len(use)); v, n = d['co'][use].copy(), d['no'][use].copy()
    if shape: v = shape(v, d)
    p = parts.setdefault(part, dict(v=[], n=[], uv=[], G=[], t=[], who=who, sheet=sh, count=0)); assert p['who'] == who
    uv = d['uv'][use]; pad = 6 / SIZE; uv_out = np.zeros_like(uv); left = np.ones(len(t), bool)
    for b in boxes:
        key = (who, tex, b, how, shrink, tint is None)
        if key not in placed: placed[key] = sheet[sh].want(int(round((b[1] - b[0] + 2 * pad) * SIZE * shrink)), int(round((b[3] - b[2] + 2 * pad) * SIZE * shrink)))
        i = placed[key]
        q = uv[at[t]]; mine = left & ((q[..., 0] >= b[0] - .002) & (q[..., 0] <= b[1] + .002) & (q[..., 1] >= b[2] - .002) & (q[..., 1] <= b[3] + .002)).all(1); left &= ~mine; inside = np.zeros(len(use), bool); inside[at[t[mine]]] = True
        waiting.append((part, sh, i, who, tex, b, how, uv, uv_out, inside, tint))
    p['v'].append(v); p['n'].append(n); p['uv'].append(uv_out); p['G'].append(d['G'][d['vi'][use]]); p['t'].append(at[t] + p['count']); p['count'] += len(use)


def fill():
    cache = {}
    for s in sheet.values(): s.pack()
    for part, sh, i, who, tex, b, how, uv, out, inside, tint in waiting:
        a = sheet[sh]; w, h = a.boxes[i]; x, y = a.at[i]; pad = 6 / SIZE; u0, u1, v0, v1 = b[0] - pad, b[1] + pad, b[2] - pad, b[3] + pad
        out[inside, 0] = (x + (uv[inside, 0] - u0) / (u1 - u0) * w) / SIZE; out[inside, 1] = (y + (v1 - uv[inside, 1]) / (v1 - v0) * h) / SIZE
        k = (who, tex)
        if k not in cache:
            sp = pic(who, tex + '_specular'); cache[k] = (pic(who, tex + '_color'), pic(who, tex + '_normal'), sp)
        def crop(im):
            y0, y1, x0, x1 = [int(round(q * SIZE)) for q in (1 - v1, 1 - v0, u0, u1)]
            yy = np.clip(np.arange(y0, y1), 0, SIZE - 1); xx = np.clip(np.arange(x0, x1), 0, SIZE - 1); c = im[yy][:, xx]
            return np.asarray(Image.fromarray((np.clip(c, 0, 1) * 255).astype('u1')).resize((w, h), Image.LANCZOS), 'f4') / 255
        col, nor = crop(cache[k][0]), crop(cache[k][1]); ro = .92 - .5 * lum(crop(cache[k][2])) if cache[k][2] is not None else np.full((h, w), .85)
        if how: col = plain(col, nor, how); ro = np.full((h, w), .92)
        if tint is not None: col = np.clip(col * tint, 0, 1)
        a.put(i, col, nor, ro)


def ring_of(objs, ys, n=96, more=.0):
    """How far out the given parts reach round the waist, by height and angle."""
    P = np.concatenate([v for o in objs for v in parts[o]['v']]); R = []
    for y in ys:
        q = P[np.abs(P[:, 1] - y) < .035]; q = q[np.abs(q[:, 0]) < .26]; a = np.arctan2(q[:, 0], q[:, 2] - .0) % (2 * np.pi); r = np.hypot(q[:, 0], q[:, 2]); e = np.zeros(n)
        for k in range(n):
            c = 2 * np.pi * k / n; near = np.abs((a - c + np.pi) % (2 * np.pi) - np.pi) < .16; e[k] = r[near].max() if near.any() else 0
        e = np.where(e == 0, e.max() * .8, e); R.append(e)
    R = np.array(R); return W.blur(R, 5, 1) + more


def wrap_part(name, place, H, cols, rows, soft_by, cloth, weigh, size):
    lo, ln, uv, tri, M, shade = W.bake(place, H, soft_by, cols, rows); h, w = H.shape
    i = sheet['cloth'].want(*size); parts[name] = dict(v=[lo], n=[ln], uv=[uv], G=[weigh(lo)], t=[tri], who=GA, sheet='cloth', count=len(lo)); return i, M, shade, cloth


def one(b):
    def f(v): g = np.zeros((len(v), len(BONES)), 'f4'); g[:, BONES.index(b)] = 1; return g
    return f



JACKET = [(.29, .71, .27, .995), (.0, .29, .175, .56), (.71, 1., .175, .56)]
FRONT = (.43, .56, .485, .60)      # the shirt's front, among the jacket's pieces


def tucked(v, d):
    """The jacket's skirt goes in under the sash."""
    y = v[:, 1] / K; t = sm(1.10, 1.04, y)[:, None]; q = to_the_wrist(v, d); q[:, [0, 2]] *= 1 - .13 * t; return q


def to_the_wrist(v, d):
    q = v.copy()
    names = [str(b) for b in d['names']]; heads = d['head'] * K 
    for side in 'LR':
        a, b = heads[list(d['bones']).index(f'{side} Forearm')], heads[list(d['bones']).index(f'{side} Hand')]; L = np.linalg.norm(b - a); ax = (b - a) / L
        k = ((v - a) @ ax) / L; near = (np.linalg.norm(np.cross(v - a, ax), axis=1) < .13) & (np.sign(v[:, 0]) == np.sign(a[0])); q += (near * sm(.15, .9, k) * .24 * L)[:, None] * ax
    return q


def skin(n, which, box):
    c = pic(n, which)[int((1 - box[3]) * SIZE):int((1 - box[2]) * SIZE), int(box[0] * SIZE):int(box[1] * SIZE)].reshape(-1, 3); L = lum(c); return np.median(c[(L > np.percentile(L, 40)) & (L < np.percentile(L, 90))], 0)


FACE = {'bearded': (.40, .60, .78, .85)}
SKIN = {k: skin(n, 'head_color', FACE.get(k, (.42, .58, .76, .83))) for k, n in HEADS.items()}
take('Jacket', 'cloth', GA, 0, 'body', JACKET, 'photo', shape=tucked, y=(.97 * K, 9), but=[FRONT])
take('Coat', 'cloth', GA, 0, 'body', JACKET, 'photo', shape=to_the_wrist, y=(.3, 9), but=[FRONT])
take('Slacks', 'cloth', GA, 0, 'body', [(.0, .285, .565, .995), (.715, 1., .565, .995)], 'photo', y=(.05, 9))
take('Shirt', 'cloth', GA, 0, 'body', [(.345, .655, .195, .27)])
take('Shirt', 'cloth', GA, 0, 'body', [FRONT])
take('Hands', 'cloth', SH, 0, 'body', [(.0, .23, .0, .168), (.77, 1., .0, .168)], y=(.3, 9), tint=SKIN['hero'] / skin(SH, 'body_color', (.06, .18, .03, .10)))
take('Boots', 'cloth', MI, 0, 'body', [(.21, .39, .01, .14), (.61, .79, .01, .14), (.25, .30, .145, .27), (.70, .75, .145, .27), (.06, .22, .52, .56), (.78, .94, .52, .56)], tint=np.array([.52, .43, .35]), y=(-1, .3))


def on_the_chest(v, d):
    q = v.copy(); q[:, 1] += .055 * K; q[:, 2] += .010; return q


take('Rig', 'cloth', MI, 3, 'equipment', [(.77, .89, .69, .86), (.64, .77, .66, .99), (.82, .95, .15, .32), (.95, 1., .11, .21), (.81, .95, .02, .14), (.51, .66, .01, .38), (.91, .93, .35, .50), (.52, .64, .39, .61)], 'fold',
     shape=on_the_chest, away=[(-1, 1, 0, 2, -1, .05), (-1, 1, 1.21, 2, -1, 1)], shrink=.7)
CAP = [(.115, .955, .235, .375), (.0, .165, .385, .53), (.335, .615, .01, .24), (.619, .99, .005, .275), (.79, .995, .375, .435)]
def over_the_hair(v, d):
    q = v.copy(); m = (v.min(0) + v.max(0)) / 2; q[:, 0] = m[0] + (v[:, 0] - m[0]) * 1.07; q[:, 2] = -.01 + (v[:, 2] + .01) * 1.045; q[:, 1] += .004; return q


take('Cap', 'cloth', CA, 1, 'head', CAP, 'fold', shrink=.5, shape=over_the_hair)


ys = np.linspace(.885, 1.10, 9) * K; ring = ring_of(['Jacket'], np.maximum(ys, 1.10 * K), more=.004)      # round and even: a sash pulls the cloth in
ring = .5 * ring + .5 * W.blur(ring, 12, 3); H, _, _ = W.wound(2048, 384, .215, [.035, .075, .12, .16, .19], .034, [.012, .016, .014, .013, .008], [4, 5, 3, 5, 4], 11)
def sash_at(u, v, h):
    y = (.888 + .195 * v) * K; f = u * ring.shape[1]; a = f.astype(int) % ring.shape[1]; b = (a + 1) % ring.shape[1]; t = f - np.floor(f); g = np.clip((y - ys[0]) / (ys[-1] - ys[0]) * (len(ys) - 1), 0, len(ys) - 1.001); j = g.astype(int); s = g - j
    r = (ring[j, a] * (1 - t) + ring[j, b] * t) * (1 - s) + (ring[j + 1, a] * (1 - t) + ring[j + 1, b] * t) * s
    lip = sm(0, .06, v) * sm(1, .94, v); r = r - .014 * (1 - lip) + .017 * h * lip; c = u * 2 * np.pi
    return np.stack([np.sin(c) * r, y + 0 * r, np.cos(c) * r], -1)
def sash_w(v):
    g = np.zeros((len(v), len(BONES)), 'f4'); t = sm(.90 * K, 1.09 * K, v[:, 1]) * .75; g[:, BONES.index('pelvis')] = 1 - t; g[:, BONES.index('spine_01')] = t; return g
made = [wrap_part('Sash', sash_at, H, 48, 11, (20, 12), lambda sh: np.clip(.62 * sh, 0, 1), sash_w, (1536, 256))]


def leg(side, close=0.):
    nu, nv = 1024, 1024; u = np.arange(nu) / nu; v = np.linspace(0, 1, nv)[:, None]; r = np.random.default_rng(7 + side); c = u * TAU
    # pleats run down the leg: deep and many at the waist and ankle, soft between; across the shin the cloth sags in rolls
    wob = .03 * W.smooth(nu, 5, 3 + side) + (.016 * np.sin(v * 5 + 2 * W.smooth(nu, 4, 9 + side)) + .006 * np.sin(v * 17 + 3 * W.smooth(nu, 5, 5 + side))) * sm(.08, .5, v)
    def ridge(k, ph): t = (u + wob) * k + ph; return 1 - np.abs((t % 1) * 2 - 1) ** 1.4
    top, low = sm(.45, .0, v), sm(.72, .97, v); H = (.30 * ridge(13, .2) + .22 * ridge(22, .7)) * (.10 + .90 * top) * (1 - .75 * low) + low * (.5 * ridge(17, .4))
    H = H + (.42 * ridge(6, .1 + side * .3) * (.5 + .5 * W.smooth(nu, 6, 40 + side)) + .16 * ridge(11, .5)) * sm(.05, .35, v) * sm(.95, .6, v)
    sag = np.sin(v * 34 + 1.9 * np.sin(c + side) + 1.6 * W.smooth(nu, 6, 21 + side)); H = H + (.34 * (.5 + .5 * W.smooth(nu, 5, 60 + side)) * (1 - np.abs(sag)) ** .7) * sm(.62, .84, v) * sm(1.0, .93, v)
    y = np.interp(v, [0, .03, .97, 1], [1.02, .99, .165, .155]); sx = 1 if side == 0 else -1
    ax = np.interp(y, [.15, .5, .75, .92, 1.02], [.121, .118, .108, .078, .070]); az = np.interp(y, [.15, .5, .92], [-.012, .010, -.004])
    rx = np.interp(y, [.155, .175, .22, .34, .50, .66, .80, .90, 1.02], [.050, .060, .073, .089, .106, .119, .117, .100, .092]); rz = np.interp(y, [.155, .175, .22, .34, .50, .66, .80, .90, 1.02], [.060, .070, .083, .102, .122, .142, .149, .138, .122])
    fit = 1 - close * np.interp(y, [.155, .20, .42, .72], [0, .28, .36, 0]); rx = rx * fit; rz = rz * fit
    def at(U, V, h):
        i = V * (nv - 1); g = lambda q: np.interp(i.ravel(), np.arange(nv), q.ravel()).reshape(i.shape); a = U * TAU; amp = .030 * (h - .45) * g(sm(0, .04, v) * sm(1, .985, v))
        x = np.sin(a) * (g(rx) + amp); z = np.cos(a) * (g(rz) + amp); x = np.where(x < 0, x * g(np.interp(y, [.15, .6, .78, 1.02], [1, .95, .85, .80])), x); X_ = g(ax) + x
        return np.stack([sx * X_, g(y), g(az) + z], -1) * K
    return H, at
def leg_w(side):
    def f(p):
        g = np.zeros((len(p), len(BONES)), 'f4'); y = p[:, 1] / K; s = 'lr'[side]; q = lambda b: BONES.index(b)
        hip = sm(.76, 1.0, y) ; knee = sm(.60, .42, y); inner = sm(.05, .0, np.abs(p[:, 0]) / K) * sm(.60, .80, y); foot = sm(.20, .155, y) * .5
        g[:, q('pelvis')] = np.maximum(hip, inner * .6); left = 1 - g[:, q('pelvis')]; g[:, q('calf_' + s)] = left * knee * (1 - foot); g[:, q('foot_' + s)] = left * knee * foot; g[:, q('thigh_' + s)] = left * (1 - knee); return g
    return f
for name, close in (('Trousers', 0.), ('Fitted', 1.)):      # full to the ankle, or close below the knee
    for side in (0, 1):
        H, at = leg(0, close); at = [at, lambda U, V, h, f=at: f(U, V, h) * [-1, 1, 1]][side]; first = not side and not close; got = wrap_part(name + 'LR'[side], at, H, 42, 34, (8, 5), lambda sh: np.clip(.64 * sh ** .8, 0, 1), leg_w(side), (1024, 1024) if first else (4, 4))
        if first: made.append(got)
        if side: p = parts[name + 'R']; p['t'][0] = p['t'][0][:, ::-1]; p['n'][0] = -p['n'][0]
        p = parts[name + 'LR'[side]]; p['t'][0] = p['t'][0][:, ::-1]; p['n'][0] = -p['n'][0]      # wound from the waist down, so bake's outside is the inside
        if first: made[-1] = (got[0], got[1] * [-1, -1, 1], *got[2:])


# --- the straps and band the pouches hang from: laid over the jacket
def shell(x, n=72):
    """The jacket's outline in the plane at x, by angle about its middle: 0 front, a quarter turn up."""
    P = np.concatenate(parts['Jacket']['v']); T = np.concatenate(parts['Jacket']['t']); r = np.random.default_rng(5); w = r.dirichlet([1, 1, 1], (len(T), 60)); Q = np.einsum('tki,tij->tkj', w, P[T]).reshape(-1, 3)
    q = Q[np.abs(Q[:, 0] - x) < .02]; c = np.array([1.24 * K, -.005]); a = np.arctan2(q[:, 1] - c[0], q[:, 2] - c[1]); d = np.hypot(q[:, 1] - c[0], q[:, 2] - c[1]); g = np.linspace(-.5, np.pi + .5, n); e = np.zeros(n)
    for i, k in enumerate(g):
        near = np.abs(a % TAU - k % TAU) < .09; e[i] = d[near].max() if near.any() else np.nan
    ok = ~np.isnan(e); e = np.interp(g, g[ok], e[ok]); e = np.array([e[max(0, i - 3):i + 4].max() for i in range(n)]); e = np.convolve(np.pad(e, 3, 'edge'), np.ones(7) / 7, 'valid'); return g, e + .003, c


def strip(points, outwards, width, thick):
    """A flat strap along the points, lying on the jacket with both its edges."""
    p = np.asarray(points); t = unit(np.gradient(p, axis=0)); n = unit(np.asarray(outwards, float)); a = unit(np.cross(n, t)); k = len(p); edge = []
    for s in (-1, 0, 1):
        q, m = on_jacket(p + a * s * width); edge.append(eased(q + unit(m + n) * thick, 5))
    edge[1] = np.where((((edge[0] + edge[2]) / 2 - edge[1]) * n).sum(1, keepdims=True) > 0, (edge[0] + edge[2]) / 2, edge[1])
    L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]) / 1.9; v, nn, uv, T = [], [], [], []
    def side(x, y, normal, u0, u1):
        base = sum(len(i) for i in v); v.append(np.stack([x, y], 1).reshape(-1, 3)); nn.append(np.repeat(normal, 2, 0)); uv.append(np.stack([np.tile([u0, u1], k), np.repeat(L, 2)], -1)); q = np.arange(k - 1) * 2 + base
        tri = np.concatenate([np.stack([q, q + 1, q + 3], -1), np.stack([q, q + 3, q + 2], -1)]); V = np.concatenate(v); f = np.cross(V[tri[:, 1]] - V[tri[:, 0]], V[tri[:, 2]] - V[tri[:, 0]]); flip = (f * np.concatenate(nn)[tri[:, 0]]).sum(1) < 0; tri[flip] = tri[flip][:, ::-1]; T.append(tri)
    side(edge[0], edge[1], n, 0., .5); side(edge[1], edge[2], n, .5, 1.); down = n * (thick + .006); side(edge[0], edge[0] - down, -a, 0., .08); side(edge[2], edge[2] - down, a, .92, 1.)
    return np.concatenate(v), np.concatenate(nn), np.concatenate(uv), np.concatenate(T)


def on_jacket(p):
    """Each point brought down onto the cloth, and which way the cloth faces there."""
    if not hasattr(on_jacket, 'Q'):
        P = np.concatenate(parts['Jacket']['v']); N_ = np.concatenate(parts['Jacket']['n']); T = np.concatenate(parts['Jacket']['t']); w = np.random.default_rng(8).dirichlet([1, 1, 1], (len(T), 160)); on_jacket.Q = np.einsum('tki,tij->tkj', w, P[T]).reshape(-1, 3); on_jacket.N = np.einsum('tki,tij->tkj', w, N_[T]).reshape(-1, 3)
    o, m = [], []
    for q in p:
        i = np.argpartition(((on_jacket.Q - q) ** 2).sum(1), 12)[:12]; o.append(on_jacket.Q[i].mean(0)); m.append(unit(on_jacket.N[i].mean(0)))
    return np.array(o), np.array(m)


def eased(x, n=3):
    x = np.array(x, float)
    for _ in range(n): x[1:-1] = (x[:-2] + 2 * x[1:-1] + x[2:]) / 4
    return x


def laid(path, k=32):
    """The way of a strap, even steps, smooth and on the cloth."""
    p = eased(path, 6); d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]); p = np.stack([np.interp(np.linspace(0, d[-1], k), d, p[:, i]) for i in range(3)], -1); p, n = on_jacket(p); return eased(p, 3), unit(eased(n, 6))


def nearest_weights(v):
    """The weights of the jacket just under each point, between the corners it lies between."""
    P = np.concatenate(parts['Jacket']['v']); G = np.concatenate(parts['Jacket']['G']); T = np.concatenate(parts['Jacket']['t']); w = np.random.default_rng(8).dirichlet([1, 1, 1], (len(T), 120)); Q = np.einsum('tki,tij->tkj', w, P[T]).reshape(-1, 3); w = w.reshape(-1, 3); out = []
    for q in v:
        i = ((Q - q) ** 2).sum(1).argmin(); far.append(np.linalg.norm(Q[i] - q)); out.append((G[T[i // 120]] * w[i][:, None]).sum(0))
    return np.array(out)


straps = []; far = []
def strap(points, outwards, width):
    v, n, uv, t = strip(points, outwards, width, .010); straps.append((v, n, uv, t))


for s in (1, -1):
    path = []
    front, back = .118 * s, -.045 * s                                # they cross behind
    for i, a in enumerate(np.linspace(-.42, np.pi + .42, 40)):
        x = front + (back - front) * sm(np.pi * .68, np.pi * 1.05, a); g, e, c = shell(x) if i % 3 == 0 or i < 2 else (g, e, c); r = np.interp(a, g, e); path.append([x, c[0] + np.sin(a) * r, c[1] + np.cos(a) * r])
    strap(*laid(np.array(path)), .017)
yb = 1.155 * K; band = ring_of(['Jacket'], [yb - .02, yb, yb + .02], n=64, more=.009).max(0); band = .6 * band + .4 * W.blur(band[None], 6, 0)[0]; a = np.arange(65) * TAU / 64
round_ = np.stack([np.sin(a), 0 * a, np.cos(a)], -1); strap(round_ * band[np.arange(65) % 64][:, None] + [0, yb, 0], round_, .019)
web = sheet['cloth'].want(64, 512)
at = 0; V_ = np.concatenate([x[0] for x in straps]); parts['Strap'] = dict(v=[V_], n=[np.concatenate([x[1] for x in straps])], uv=[np.concatenate([x[2] for x in straps])], G=[nearest_weights(V_)], t=[], who=GA, sheet='cloth', count=len(V_))
for x in straps: parts['Strap']['t'].append(x[3] + at); at += len(x[0])

print('straps off the jacket, mm: middle %.0f, most %.0f' % (np.median(far) * 1000, max(far) * 1000))
fill()
for name, (i, M, shade, cloth) in zip(['Sash', 'Trousers'], made):
    a = sheet['cloth']; w, h = a.boxes[i]; x, y = a.at[i]; c = cloth(shade); im = lambda q: np.asarray(Image.fromarray((np.clip(q, 0, 1) * 255).astype('u1')).resize((w, h), Image.LANCZOS), 'f4') / 255
    a.put(i, im(np.repeat(c[..., None], 3, -1)) * (1 + .05 * grain[:h, :w, None]), im(M * .5 + .5), .93)
    for part in ([name] if name == 'Sash' else ['TrousersL', 'TrousersR', 'FittedL', 'FittedR']):
        uv = parts[part]['uv'][0]; parts[part]['uv'] = [np.stack([(x + 1 + uv[:, 0] * (w - 2)) / SIZE, (y + 1 + uv[:, 1] * (h - 2)) / SIZE], -1)]
a = sheet['cloth']; w, h = a.boxes[web]; x, y = a.at[web]; q, r = np.meshgrid(np.linspace(-1, 1, w), np.arange(h)); edge = np.abs(np.abs(q) - .78) < .05
a.put(web, np.clip(.60 * (1 + .10 * np.sin(r * 1.6) - .25 * edge) * (1 + .05 * grain[:h, :w]), 0, 1)[..., None] * np.ones(3), np.stack([.5 - .18 * edge * np.sign(q), .5 + .06 * np.cos(r * 1.6), np.full(q.shape, .97)], -1), .85)
for part in ('Strap',): uv = parts[part]['uv'][0]; parts[part]['uv'] = [np.stack([(x + 2 + uv[:, 0] * (w - 4)) / SIZE, (y + 2 + uv[:, 1] * (h - 4)) / SIZE], -1)]


# --- heads, each with its own picture and what the face can do
def turn(v, at, axis, by):
    c, s = np.cos(by), np.sin(by); q = v - at
    return at + (np.stack([q[:, 0], c * q[:, 1] - s * q[:, 2], s * q[:, 1] + c * q[:, 2]], -1) if axis == 0 else np.stack([c * q[:, 0] + s * q[:, 2], q[:, 1], -s * q[:, 0] + c * q[:, 2]], -1))


def share(d, use, *names): return sum(d['W'][d['vi'][use]][:, [i for i, b in enumerate(d['names']) if str(b) == n]].sum(1) for n in names)[:, None]


def save(im, f, q=90): Image.fromarray((np.clip(im, 0, 1) * 255).astype('u1')).save(f'{OUT}/{f}.webp', quality=q, method=6)


def halved(im, n): return np.asarray(Image.fromarray((np.clip(im, 0, 1) * 255).astype('u1')).resize((n, n), Image.LANCZOS), 'f4') / 255


def neck_of(d):
    '''How far the skin of the neck is from its middle, by height and angle.'''
    t = d['tri'][d['mat'] == [i for i, m in enumerate(d['mats']) if 'head' in str(m)][0]]; r = np.random.default_rng(1).dirichlet([1, 1, 1], (len(t), 30)); p = np.einsum('tki,tij->tkj', r, d['co'][t]).reshape(-1, 3) / K; out = np.full((8, 24), np.nan); a = np.arctan2(p[:, 0], p[:, 2] + .03); e = np.hypot(p[:, 0], p[:, 2] + .03)
    for i in range(8):
        for k in range(24):
            m = (np.abs(p[:, 1] - NECK[i]) < .012) & (np.abs((a - k * TAU / 24 + np.pi) % TAU - np.pi) < .2); out[i, k] = e[m].max() if m.sum() > 2 else np.nan
    return out


NECK = np.linspace(1.44, 1.56, 8); COLLAR = neck_of(person(GA))


def filled(k):
    for i in range(len(k) - 2, -1, -1): k[i] = np.where(np.isnan(k[i]), k[i + 1], k[i])      # below the end of a short neck: as it ends
    return np.where(np.isnan(k), 1, k)


def widened(v, d):
    k = (filled(COLLAR) / filled(neck_of(d))).clip(.97, 1.35); q = v / K; a = (np.arctan2(q[:, 0], q[:, 2] + .03) / TAU * 24) % 24; i = np.clip((q[:, 1] - NECK[0]) / (NECK[1] - NECK[0]), 0, 6.999); i0, a0 = i.astype(int), a.astype(int); fi, fa = i - i0, a - a0
    f = sum(k[i0 + di, (a0 + da) % 24] * (fi if di else 1 - fi) * (fa if da else 1 - fa) for di in (0, 1) for da in (0, 1)); f = 1 + (f - 1) * sm(1.555, 1.515, q[:, 1]); o = v.copy(); o[:, 0] *= f; o[:, 1] -= .035 * sm(1.545, 1.49, q[:, 1]); o[:, 2] = (q[:, 2] + .03) * f * K - .03 * K; return o


for name, who in HEADS.items():
    d = person(who); t = d['tri'][d['mat'] == [i for i, m in enumerate(d['mats']) if 'head' in str(m)][0]]; use = np.unique(t); at = np.full(len(d['co']), -1); at[use] = np.arange(len(use)); uv = d['uv'][use].copy(); uv[:, 1] = 1 - uv[:, 1]
    v = d['co'][use] if who == GA else widened(d['co'][use], d); J = lambda n: d['head'][list(d['bones']).index(n)] * K; blink, look = v.copy(), v.copy()
    for s in 'RL':
        blink += (turn(v, J(s + 'Eye'), 0, .52) - v) * share(d, use, s + 'EyeBlinkTop') + (turn(v, J(s + 'Eye'), 0, -.12) - v) * share(d, use, s + 'EyeBlinkBottom'); look += (turn(v, J(s + 'Eye'), 1, .24) - v) * share(d, use, s + 'Eye')
    talk = v + (turn(v, J('MJaw'), 0, .13) - v) * share(d, use, 'MJaw', 'MBottomLip', 'MTongue', 'LMouthBottom', 'RMouthBottom')
    parts['Head_' + name] = dict(v=[v], n=[d['no'][use]], uv=[uv], G=[d['G'][d['vi'][use]]], t=[at[t]], who=who, sheet=None, count=len(use), moves=[blink - v, talk - v, look - v])
    col = pic(who, 'head_color').copy(); eye = pic(HEADS['adult'], 'head_color'); yy, xx = np.mgrid[:SIZE, :SIZE] / SIZE; m = sm(.0190, .0178, np.hypot(xx - .2639, yy - .9325))[..., None]; col = col * (1 - m) + eye * m      # brown eyes
    save(halved(col, 1024), f'T_Head_{name}'); save(halved(pic(who, 'head_normal'), 1024), f'T_Head_{name}_Normal', 88)
    sp = pic(who, 'head_specular'); save(halved(np.clip(.80 - .55 * lum(sp), .32, 1) if sp is not None else np.full((SIZE, SIZE), .62), 512), f'T_Head_{name}_Rough', 85)
a = sheet['cloth']; save(a.col, 'T_Cloth'); save(a.nor, 'T_Cloth_Normal', 88); save(halved(a.rough, 512), 'T_Cloth_Rough', 85)
lin = lambda c: ((np.asarray(c) + .055) / 1.055) ** 2.4
print('the hero\'s skin, linear', lin(SKIN['hero']).round(4))
json.dump({k: [round(float(x), 4) for x in lin(v) / lin(SKIN['hero'])] for k, v in SKIN.items()}, open(f'{OUT}/skins.json', 'w'))

# --- one glb, a skinned mesh per part
buf = b''; views, accs, meshes, nodes, skins = [], [], [], [], []


def put(a, typ, comp, target=None):
    global buf
    a = np.ascontiguousarray(a); buf += b'\0' * (-len(buf) % 4); v = {'buffer': 0, 'byteOffset': len(buf), 'byteLength': a.nbytes}; buf += a.tobytes()
    if target: v['target'] = target
    views.append(v); e = {'bufferView': len(views) - 1, 'componentType': comp, 'count': len(a), 'type': typ}
    if typ == 'VEC3': e['min'], e['max'] = a.min(0).tolist(), a.max(0).tolist()
    accs.append(e); return len(accs) - 1


for b in BONES:
    p = rig.parent[b]; R = rig.R[p].T @ rig.R[b] if p else rig.R[b]; t = rig.R[p].T @ (rig.p[b] - rig.p[p]) if p else rig.p[b]; m = np.eye(4); m[:3, :3] = R; m[:3, 3] = t
    nodes.append({'name': b, 'matrix': m.T.ravel().tolist(), 'children': [BONES.index(c) for c in BONES if rig.parent[c] == b]})
    if not nodes[-1]['children']: del nodes[-1]['children']
total = 0
for name, p in parts.items():
    v, n, uv, G, t = np.concatenate(p['v']), unit(np.concatenate(p['n'])), np.concatenate(p['uv']), np.concatenate(p['G']), np.concatenate(p['t'])
    if name in ('Jacket', 'Coat'):      # a cuff goes with the forearm, not with the hand in it
        G = G.copy()
        for s in 'lr':
            h = [i for i, b in enumerate(BONES) if b.endswith('_' + s) and (b.startswith('hand') or b.split('_')[0] in ('thumb', 'index', 'middle', 'ring', 'pinky'))]; G[:, BONES.index('lowerarm_' + s)] += G[:, h].sum(1); G[:, h] = 0
    # corners that say the same are one point
    _, first, back = np.unique(np.column_stack([v * 20000, n * 60, uv * 8192]).round().astype(int), axis=0, return_index=True, return_inverse=True); t = back.ravel()[t]; t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]; v, n, uv, G = v[first], n[first], uv[first], G[first]
    j = np.argsort(-G, 1)[:, :4]; w = np.take_along_axis(G, j, 1); w = w / w.sum(1, keepdims=True); w[w < .01] = 0; w = w / w.sum(1, keepdims=True); joints = np.unique(j[w > 0]); at = np.zeros(len(BONES), int); at[joints] = np.arange(len(joints)); m = []
    for b in joints:
        R, o = person(p['who'])['hang'][BONES[b]]; M = np.eye(4); M[:3, :3] = R; M[:3, 3] = o; m.append(np.linalg.inv(M).T)
    j = np.where(w > 0, at[j], 0)
    a = {'POSITION': put(v.astype('<f4'), 'VEC3', 5126, 34962), 'NORMAL': put(n.astype('<f4'), 'VEC3', 5126, 34962), 'TEXCOORD_0': put(uv.astype('<f4'), 'VEC2', 5126, 34962), 'JOINTS_0': put(j.astype('u1'), 'VEC4', 5121, 34962), 'WEIGHTS_0': put(w.astype('<f4'), 'VEC4', 5126, 34962)}
    if name in ('Jacket', 'Coat'):      # which cloth is sleeve, for a waistcoat over a shirt
        arm = G[:, [i for i, b in enumerate(BONES) if b.startswith(('upperarm', 'lowerarm', 'hand'))]].sum(1); a['COLOR_0'] = put(np.stack([sm(.45, .6, arm), 0 * arm, 0 * arm, 1 + 0 * arm], -1).astype('<f4'), 'VEC4', 5126, 34962)
    e = {'attributes': a, 'indices': put(t.ravel().astype('<u4'), 'SCALAR', 5125, 34963)}; mesh = {'name': name, 'primitives': [e]}
    if 'moves' in p: e['targets'] = [{'POSITION': put(q[first].astype('<f4'), 'VEC3', 5126)} for q in p['moves']]; mesh['weights'] = [0, 0, 0]; mesh['extras'] = {'targetNames': ['blink', 'talk', 'look']}
    skins.append({'joints': joints.tolist(), 'inverseBindMatrices': put(np.array(m, '<f4').reshape(-1, 16), 'MAT4', 5126), 'skeleton': 0, 'name': name}); meshes.append(mesh); nodes.append({'name': name, 'mesh': len(meshes) - 1, 'skin': len(skins) - 1}); print('%-14s %6d triangles %6d points %3d joints' % (name, len(t), len(v), len(joints)))
g = {'asset': {'version': '2.0', 'copyright': 'Parts Copyright (c) 2020 Microsoft, MIT licence'}, 'scene': 0, 'scenes': [{'nodes': [0] + list(range(len(BONES), len(nodes)))}], 'nodes': nodes, 'meshes': meshes, 'skins': skins, 'buffers': [{'byteLength': len(buf)}], 'bufferViews': views, 'accessors': accs}
j = json.dumps(g, separators=(',', ':')).encode(); j += b' ' * (-len(j) % 4); buf += b'\0' * (-len(buf) % 4)
open(f'{OUT}/real_men.glb', 'wb').write(b'glTF' + struct.pack('<II', 2, 28 + len(j) + len(buf)) + struct.pack('<I', len(j)) + b'JSON' + j + struct.pack('<I', len(buf)) + b'BIN\0' + buf)
