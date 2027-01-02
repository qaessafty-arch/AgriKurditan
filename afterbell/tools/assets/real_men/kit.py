"""What the builders of Rojan's men and women share: people of the Microsoft
Rocketbox library (MIT) hung on the game's skeleton, their pictures packed on one
sheet and stripped of their dye, wound cloth, and the file written at the end.
"""
import glob, json, os, struct, sys
import numpy as np
from PIL import Image
from rocketbox_rig import Rig, BONES, game_bone, unit
import wound_cloth as W
RAW, TEX, UAL, OUT = sys.argv[1:5]; os.makedirs(OUT, exist_ok=True)
rig = Rig(UAL); K = 1.01; SIZE = 2048; TAU = 2 * np.pi
people = {}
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
    i = sheet['cloth'].want(*size); parts[name] = dict(v=[lo], n=[ln], uv=[uv], G=[weigh(lo)], t=[tri], who=body, sheet='cloth', count=len(lo)); return i, M, shade, cloth


def one(b):
    def f(v): g = np.zeros((len(v), len(BONES)), 'f4'); g[:, BONES.index(b)] = 1; return g
    return f


def skin(n, which, box):
    c = pic(n, which)[int((1 - box[3]) * SIZE):int((1 - box[2]) * SIZE), int(box[0] * SIZE):int(box[1] * SIZE)].reshape(-1, 3); L = lum(c); return np.median(c[(L > np.percentile(L, 40)) & (L < np.percentile(L, 90))], 0)


def turn(v, at, axis, by):
    c, s = np.cos(by), np.sin(by); q = v - at
    return at + (np.stack([q[:, 0], c * q[:, 1] - s * q[:, 2], s * q[:, 1] + c * q[:, 2]], -1) if axis == 0 else np.stack([c * q[:, 0] + s * q[:, 2], q[:, 1], -s * q[:, 0] + c * q[:, 2]], -1))


def share(d, use, *names): return sum(d['W'][d['vi'][use]][:, [i for i, b in enumerate(d['names']) if str(b) == n]].sum(1) for n in names)[:, None]


def save(im, f, q=90): Image.fromarray((np.clip(im, 0, 1) * 255).astype('u1')).save(f'{OUT}/{f}.webp', quality=q, method=6)


def halved(im, n): return np.asarray(Image.fromarray((np.clip(im, 0, 1) * 255).astype('u1')).resize((n, n), Image.LANCZOS), 'f4') / 255


def start(who):
    """The skeleton takes the lengths of `who`; all the library's men share one set of bones, all its women another."""
    global body
    body = who; d = np.load(f'{RAW}/{who}.npz'); rig.measure(d['bones'], d['head'] * K)


buf = b''; views, accs, meshes, nodes, skins = [], [], [], [], []


def put(a, typ, comp, target=None):
    global buf
    a = np.ascontiguousarray(a); buf += b'\0' * (-len(buf) % 4); v = {'buffer': 0, 'byteOffset': len(buf), 'byteLength': a.nbytes}; buf += a.tobytes()
    if target: v['target'] = target
    views.append(v); e = {'bufferView': len(views) - 1, 'componentType': comp, 'count': len(a), 'type': typ}
    if typ == 'VEC3': e['min'], e['max'] = a.min(0).tolist(), a.max(0).tolist()
    accs.append(e); return len(accs) - 1


def write(file, cuffs):
    '''One glb, a skinned mesh per part. `cuffs`: the parts with sleeves.'''
    global buf
    for b in BONES:
        p = rig.parent[b]; R = rig.R[p].T @ rig.R[b] if p else rig.R[b]; t = rig.R[p].T @ (rig.p[b] - rig.p[p]) if p else rig.p[b]; m = np.eye(4); m[:3, :3] = R; m[:3, 3] = t
        nodes.append({'name': b, 'matrix': m.T.ravel().tolist(), 'children': [BONES.index(c) for c in BONES if rig.parent[c] == b]})
        if not nodes[-1]['children']: del nodes[-1]['children']
    total = 0
    for name, p in parts.items():
        v, n, uv, G, t = np.concatenate(p['v']), unit(np.concatenate(p['n'])), np.concatenate(p['uv']), np.concatenate(p['G']), np.concatenate(p['t'])
        if name in cuffs:      # a cuff goes with the forearm, not with the hand in it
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
        if name in cuffs:      # which cloth is sleeve, for a waistcoat over a shirt
            arm = G[:, [i for i, b in enumerate(BONES) if b.startswith(('upperarm', 'lowerarm', 'hand'))]].sum(1); a['COLOR_0'] = put(np.stack([sm(.45, .6, arm), 0 * arm, 0 * arm, 1 + 0 * arm], -1).astype('<f4'), 'VEC4', 5126, 34962)
        e = {'attributes': a, 'indices': put(t.ravel().astype('<u4'), 'SCALAR', 5125, 34963)}; mesh = {'name': name, 'primitives': [e]}
        if 'moves' in p: e['targets'] = [{'POSITION': put(q[first].astype('<f4'), 'VEC3', 5126)} for q in p['moves']]; mesh['weights'] = [0, 0, 0]; mesh['extras'] = {'targetNames': ['blink', 'talk', 'look']}
        skins.append({'joints': joints.tolist(), 'inverseBindMatrices': put(np.array(m, '<f4').reshape(-1, 16), 'MAT4', 5126), 'skeleton': 0, 'name': name}); meshes.append(mesh); nodes.append({'name': name, 'mesh': len(meshes) - 1, 'skin': len(skins) - 1}); print('%-14s %6d triangles %6d points %3d joints' % (name, len(t), len(v), len(joints)))
    g = {'asset': {'version': '2.0', 'copyright': 'Parts Copyright (c) 2020 Microsoft, MIT licence'}, 'scene': 0, 'scenes': [{'nodes': [0] + list(range(len(BONES), len(nodes)))}], 'nodes': nodes, 'meshes': meshes, 'skins': skins, 'buffers': [{'byteLength': len(buf)}], 'bufferViews': views, 'accessors': accs}
    j = json.dumps(g, separators=(',', ':')).encode(); j += b' ' * (-len(j) % 4); buf += b'\0' * (-len(buf) % 4)
    open(f'{OUT}/{file}', 'wb').write(b'glTF' + struct.pack('<II', 2, 28 + len(j) + len(buf)) + struct.pack('<I', len(j)) + b'JSON' + j + struct.pack('<I', len(buf)) + b'BIN\0' + buf)
