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
import json
import numpy as np
from kit import *
import wound_cloth as W
HEADS = {'hero': 'Police_Male_07', 'bearded': 'Gardener_Male_01', 'young': 'Male_Adult_20', 'adult': 'Business_Male_06', 'elder': 'Medical_Male_03',
         'herder': 'Sports_Male_01', 'driver': 'Military_Male_04', 'mason': 'Military_Male_05', 'smith': 'Police_Male_01', 'grandfather': 'Security_Male_01'}
CROWD = ('herder', 'driver', 'mason', 'smith', 'grandfather')      # seen from further off: smaller pictures
SH, MI, GA, CA = 'Wood_Male_01', 'Military_Male_01', 'Gardener_Male_01', 'Military_Male_02'
start(GA)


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


FACE = {'bearded': (.40, .60, .78, .85)}
PALER = {'driver': 1.13, 'smith': 1.13, 'herder': .88}
SKIN = {k: skin(n, 'head_color', FACE.get(k, (.42, .58, .76, .83))) * PALER.get(k, 1) for k, n in HEADS.items()}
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
        H, at = leg(0, close); at = [at, lambda U, V, h, f=at: f(U, V, h) * [-1, 1, 1]][side]; first = not side and not close; got = wrap_part(name + 'LR'[side], at, H, 42, 34, (8, 5), lambda sh: np.clip(.27 + .36 * sh ** .8, 0, 1), leg_w(side), (1024, 1024) if first else (4, 4))
        if first: made.append(got)
        if side: p = parts[name + 'R']; p['t'][0] = p['t'][0][:, ::-1]; p['n'][0] = -p['n'][0]
        p = parts[name + 'LR'[side]]; p['t'][0] = p['t'][0][:, ::-1]; p['n'][0] = -p['n'][0]      # wound from the waist down, so bake's outside is the inside
        if first: made[-1] = (got[0], got[1] * [-1, -1, 1], *got[2:])



def seat(name, cols=20, rows=8):
    """The bag of cloth between the legs, hung from the waist: unseen on a man who stands, it closes the gap when he sits."""
    u, v = np.meshgrid(np.linspace(0, 1, cols + 1), np.linspace(0, 1, rows + 1)); a = u * TAU; y = 1.03 - .285 * np.sin(v * np.pi / 2) ** 1.2; r = np.cos(v * np.pi / 2) ** .42 * (1 + .26 * sm(.885, .935, y))      # out to the sash, so nothing shows below it
    P = np.stack([np.sin(a) * .150 * r, y, .004 + np.cos(a) * .122 * r], -1).reshape(-1, 3) * K; q = np.arange(cols * (rows + 1) + rows + 1).reshape(rows + 1, cols + 1)
    T = np.concatenate([np.stack([q[:-1, :-1], q[1:, :-1], q[1:, 1:]], -1).reshape(-1, 3), np.stack([q[:-1, :-1], q[1:, 1:], q[:-1, 1:]], -1).reshape(-1, 3)])
    N = P - np.array([0, .93, .004]) * K; N = unit(N / np.array([.150, .19, .122]) ** 2); f = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); T = T[np.linalg.norm(f, axis=1) > 1e-7]; f = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); back = (f * N[T[:, 0]]).sum(1) < 0
    if back.mean() > .5: T = T[:, ::-1]
    G = np.zeros((len(P), len(BONES)), 'f4'); x = P[:, 0] / K; out = .45 * sm(.03, .13, np.abs(x)) * sm(1.0, .84, P[:, 1] / K); G[:, BONES.index('pelvis')] = 1 - out; G[x >= 0, BONES.index('thigh_l')] = out[x >= 0]; G[x < 0, BONES.index('thigh_r')] = out[x < 0]
    p = parts[name]; p['t'][0] = np.concatenate([p['t'][0], T + len(p['v'][0])]); p['v'][0] = np.concatenate([p['v'][0], P]); p['n'][0] = np.concatenate([p['n'][0], N]); p['G'][0] = np.concatenate([p['G'][0], G]); p['uv'][0] = np.concatenate([p['uv'][0], np.stack([u * .98 + .01, .02 + v * .30], -1).reshape(-1, 2)]); p['count'] = len(p['v'][0])


for name in ('TrousersL', 'FittedL'): seat(name)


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


def without_hat(d, t):
    '''The head itself, and the eyes and mouth; not the cap and collar pieces some have on the same picture.'''
    at = d['vi'][t]; root = np.arange(len(d['W']))
    for _ in range(60):
        low = root[at].min(1); new = root.copy(); np.minimum.at(new, at.ravel(), np.repeat(low, 3)); new = new[new]
        if (new == root).all(): break
        root = new
    piece = root[at[:, 0]]; keep = np.zeros(len(t), bool); most = max(np.unique(piece), key=lambda k: (piece == k).sum())
    for k in np.unique(piece):
        m = piece == k; c = d['uv'][t[m]].reshape(-1, 2).mean(0); keep |= m & ((k == most) | ((c[0] < .36) & (1 - c[1] > .58) & (np.abs(d['co'][t[m]].reshape(-1, 3)[:, 0]).max() < .065)))
    return t[keep]


for name, who in HEADS.items():
    d = person(who); t = d['tri'][d['mat'] == [i for i, m in enumerate(d['mats']) if 'head' in str(m)][0]]; t = without_hat(d, t) if name in CROWD else t; use = np.unique(t); at = np.full(len(d['co']), -1); at[use] = np.arange(len(use)); uv = d['uv'][use].copy(); uv[:, 1] = 1 - uv[:, 1]
    v = d['co'][use] if who == GA else widened(d['co'][use], d); J = lambda n: d['head'][list(d['bones']).index(n)] * K; blink, look = v.copy(), v.copy()
    for s in 'RL':
        blink += (turn(v, J(s + 'Eye'), 0, .52) - v) * share(d, use, s + 'EyeBlinkTop') + (turn(v, J(s + 'Eye'), 0, -.12) - v) * share(d, use, s + 'EyeBlinkBottom'); look += (turn(v, J(s + 'Eye'), 1, .24) - v) * share(d, use, s + 'Eye')
    talk = v + (turn(v, J('MJaw'), 0, .13) - v) * share(d, use, 'MJaw', 'MBottomLip', 'MTongue', 'LMouthBottom', 'RMouthBottom')
    parts['Head_' + name] = dict(v=[v], n=[d['no'][use]], uv=[uv], G=[d['G'][d['vi'][use]]], t=[at[t]], who=who, sheet=None, count=len(use), moves=[blink - v, talk - v, look - v])
    col = (pic(who, 'head_color') * PALER.get(name, 1)).clip(0, 1); eye = pic(HEADS['adult'], 'head_color'); yy, xx = np.mgrid[:SIZE, :SIZE] / SIZE; m = sm(.0190, .0178, np.hypot(xx - .2639, yy - .9325))[..., None]; col = col * (1 - m) + eye * m      # brown eyes
    big = 512 if name in CROWD else 1024; print(name, len(t), 'triangles'); save(halved(col, big), f'T_Head_{name}'); save(halved(pic(who, 'head_normal'), big), f'T_Head_{name}_Normal', 88)
    sp = pic(who, 'head_specular'); save(halved(np.clip(.80 - .55 * lum(sp), .32, 1) if sp is not None else np.full((SIZE, SIZE), .62), big // 2), f'T_Head_{name}_Rough', 85)
a = sheet['cloth']; save(a.col, 'T_Cloth'); save(a.nor, 'T_Cloth_Normal', 88); save(halved(a.rough, 512), 'T_Cloth_Rough', 85)
lin = lambda c: ((np.asarray(c) + .055) / 1.055) ** 2.4
print('the hero\'s skin, linear', lin(SKIN['hero']).round(4))
json.dump({k: [round(float(x), 4) for x in lin(v) / lin(SKIN['hero'])] for k, v in SKIN.items()}, open(f'{OUT}/skins.json', 'w'))

write('real_men.glb', ('Jacket', 'Coat'))
