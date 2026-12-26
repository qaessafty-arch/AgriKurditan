"""Fits the men's clothes to a man's skeleton. The last step after build_people.py.

fit_men.py PEOPLE_GLB BODY_GLTF [OUT_GLB]

build_people.py drapes the clothes on the game's own skeleton, a slight one
that came with a woman's body. This moves every man's part (all but "W_") onto
the lengths of a grown man, then lets a man's body push the cloth out where it
would come through. BODY_GLTF is Superhero_Male_FullBody.gltf of Quaternius'
Universal Base Characters (CC0); it is only the tailor's dummy and is not
shipped. Needs numpy alone. Running it on a fitted file changes nothing.

The joints are the same as player/rojan_men.gd FRAME; a test holds the two
together.
"""
import json, os, struct, sys
import numpy as np

SHOULDER, HIP = .187, .095            # each side, from the middle (m)
UPPERARM, FOREARM = .284, .270        # legs keep their lengths: 15 mm of knee lifts the feet when crouching
TRUNK = .505                          # hip joints to shoulder joints, upright
CLEAR = .006                          # cloth to skin

OVER = ('Collar', 'Strap0', 'Strap1', 'Band', 'Pouch', 'Pack', 'Sash', 'Belt')

TYPES = {5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}
WIDTH = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}
END = {'thigh': 'calf', 'calf': 'foot', 'upperarm': 'lowerarm', 'lowerarm': 'hand'}
# how much thicker the cloth is cut, across and front to back
# the dummy is a superhero: this much of his bulk is a grown man's
BUILD = {'upperarm': .88, 'lowerarm': .92, 'thigh': .88, 'calf': .90, 'spine': .93, 'pelvis': .93, 'clavicle': .85}
THICK = {'upperarm': 1.06, 'lowerarm': 1.04, 'thigh': 1.03, 'calf': 1.03}


class File:
    def __init__(self, path):
        if path.endswith('.glb'):
            d = open(path, 'rb').read(); n = struct.unpack('<I', d[12:16])[0]
            self.g = json.loads(d[20:20 + n]); self.b = [bytearray(d[28 + n:])]
        else:
            self.g = json.load(open(path)); at = os.path.dirname(path)
            self.b = [bytearray(open(os.path.join(at, x['uri']), 'rb').read()) for x in self.g['buffers']]

    def view(self, i):
        a = self.g['accessors'][i]; v = self.g['bufferViews'][a['bufferView']]
        t = np.dtype(TYPES[a['componentType']]); c = WIDTH[a['type']]
        return np.ndarray((a['count'], c), t, self.b[v['buffer']], v.get('byteOffset', 0) + a.get('byteOffset', 0),
                          (v.get('byteStride') or t.itemsize * c, t.itemsize))

    def read(self, i):
        x = self.view(i).astype(float) if self.g['accessors'][i]['componentType'] == 5126 else self.view(i).copy()
        return x / np.iinfo(x.dtype).max if self.g['accessors'][i].get('normalized') else x

    def write(self, i, x):
        self.view(i)[:] = x
        a = self.g['accessors'][i]
        if 'min' in a:
            a['min'] = [float(k) for k in self.view(i).min(0)]; a['max'] = [float(k) for k in self.view(i).max(0)]

    def skin(self, i):
        s = self.g['skins'][i]
        names = [self.g['nodes'][j]['name'] for j in s['joints']]
        rest = np.linalg.inv(self.read(s['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1))
        return names, {n: rest[k][:3, 3] for k, n in enumerate(names)}

    def save(self, path):
        j = json.dumps(self.g, separators=(',', ':')).encode(); j += b' ' * (-len(j) % 4); b = bytes(self.b[0])
        with open(path, 'wb') as f:
            f.write(struct.pack('<III', 0x46546C67, 2, 28 + len(j) + len(b)) + struct.pack('<II', len(j), 0x4E4F534A) + j
                    + struct.pack('<II', len(b), 0x004E4942) + b)


def grown(at):
    """Where a man's joints are, from where `at` has them."""
    out = {n: p.copy() for n, p in at.items()}
    hip, top = at['thigh_l'][1], at['upperarm_l'][1]
    up = lambda y: hip + (y - hip) * TRUNK / (top - hip)
    for n in ('spine_01', 'spine_02', 'spine_03', 'clavicle_l', 'clavicle_r', 'neck_01'):
        out[n][1] = up(at[n][1])
    for n in out:
        if n.lower().startswith('head'): out[n][1] += out['neck_01'][1] - at['neck_01'][1]
    for s, g in (('_l', 1), ('_r', -1)):
        lift = up(top) - top
        x = {'upperarm': SHOULDER, 'lowerarm': SHOULDER + UPPERARM, 'hand': SHOULDER + UPPERARM + FOREARM}
        for n in out:
            if not n.endswith(s): continue
            k = n.split('_')[0]
            if k in x: out[n][0] = g * x[k]
            elif k in ('thumb', 'index', 'middle', 'ring', 'pinky'): out[n][0] += g * x['hand'] - at['hand' + s][0]
            elif k in ('thigh', 'calf', 'foot', 'ball'): out[n][0] = g * HIP
            if k in ('upperarm', 'lowerarm', 'hand', 'thumb', 'index', 'middle', 'ring', 'pinky'): out[n][1] += lift
    return out


def move(p, b, w, names, at, to, thick=THICK):
    """Points `p` as their bones move from `at` to `to`; each bone's piece is
    stretched along the bone and keeps its thickness, but for `thick`."""
    out = np.zeros_like(p); w = w / np.maximum(w.sum(1, keepdims=True), 1e-9)
    tall = TRUNK / (at['upperarm_l'][1] - at['thigh_l'][1])
    for i, n in enumerate(names):
        k = (w * (b == i)).sum(1)
        if k.max() <= 0: continue
        part = n.split('_')[0]; s = np.ones(3)
        if part in END:
            e = END[part] + n[-2:]; ax = 0 if 'arm' in part else 1
            s[:] = thick.get(part, 1); s[ax] = (to[e][ax] - to[n][ax]) / (at[e][ax] - at[n][ax])
        elif part in ('pelvis', 'spine'): s[1] = tall
        elif part == 'clavicle':
            u = 'upperarm' + n[-2:]; s[0] = (to[u][0] - to[n][0]) / (at[u][0] - at[n][0])
        if part in ('pelvis', 'spine', 'clavicle') and part in thick: s[2] = thick[part]; s[0] *= thick[part]
        if n == 'spine_03': s[0] = thick.get(part, 1) * to['upperarm_l'][0] / at['upperarm_l'][0]
        out += k[:, None] * (to[n] + (p - at[n]) * s)
    return out


def normals(p, f):
    """Vertex normals; points in one place share theirs."""
    fn = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
    _, one = np.unique(np.round(p, 5), axis=0, return_inverse=True); one = one.ravel()
    n = np.zeros((one.max() + 1, 3))
    for k in range(3): np.add.at(n, one[f[:, k]], fn)
    n = n[one]
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def nearest(p, to):
    return np.concatenate([((c[:, None] - to[None]) ** 2).sum(2).argmin(1) for c in np.array_split(p, max(1, len(p) // 200))])


def pushed(p, f, body, bn, top, rounds=3):
    """`p` moved out of the body: nowhere nearer its skin than CLEAR. The push
    is spread over the neighbours so that the cloth stays smooth."""
    _, first, one = np.unique(np.round(p, 5), axis=0, return_index=True, return_inverse=True); one = one.ravel()
    q = p[first].copy(); e = one[np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])]
    total = np.zeros(len(q))
    for _ in range(rounds):
        near = nearest(q, body)
        d = q - body[near]; out = (d * bn[near]).sum(1); aside = np.linalg.norm(d - out[:, None] * bn[near], axis=1)
        need = np.where((out < CLEAR) & (out > -.05) & (aside < .03), CLEAR - out, 0)
        need *= 1 - np.clip((q[:, 1] - top + .06) / .05, 0, 1) * (np.abs(q[:, 0]) < .15)      # the collar's seat is the neck's, not his
        if need.max() <= 1e-4: break
        soft = need.copy()
        for _ in range(4):
            a = np.zeros(len(q)); c = np.zeros(len(q))
            for i, j in ((0, 1), (1, 0)): np.add.at(a, e[:, i], soft[e[:, j]]); np.add.at(c, e[:, i], 1)
            soft = np.maximum(need, .5 * soft + .5 * a / np.maximum(c, 1))
        was = q.copy(); q += bn[near] * soft[:, None]; total = np.maximum(total, soft)
        legs = (was[:, 1] < .84) & (np.abs(was[:, 0]) > .004)      # a leg stays on its own side
        q[legs, 0] = np.sign(was[legs, 0]) * np.maximum(np.sign(was[legs, 0]) * q[legs, 0], np.minimum(np.abs(was[legs, 0]), .012))
    return q[one], total.max()


def hemmed(p, f):
    """The sleeves' ends cut straight and round, a little closer to the wrist:
    the draped edge ran in steps of 15 mm."""
    _, first, one = np.unique(np.round(p, 5), axis=0, return_index=True, return_inverse=True); one = one.ravel()
    q = p[first].copy(); e = one[np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])]
    have = {(a, b) for a, b in e}; after = {a: b for a, b in have if (b, a) not in have}
    for side in (-1, 1):
        start = next(a for a in after if side * q[a, 0] > .5); loop = [start]
        while after[loop[-1]] != start: loop.append(after[loop[-1]])
        ring = q[loop]; mid = ring.mean(0); n = len(loop)
        # evenly round the wrist: the first two waves of the outline, no smaller ones
        c = ring[:, 1] + 1j * ring[:, 2]; k = np.fft.fft(c); k[np.abs(np.fft.fftfreq(n, 1 / n)) > 1] = 0; c = np.fft.ifft(k)
        new = np.stack([np.full(n, side * np.abs(ring[:, 0]).max()), c.real, c.imag], 1)
        new[:, 1:] = mid[1:] + (new[:, 1:] - mid[1:]) * .90
        moved = new - ring; q[loop] = new
        # the cloth behind the edge goes with it, less and less
        near = np.where((side * q[:, 0] > side * mid[0] - .045) & ~np.isin(np.arange(len(q)), loop))[0]
        by = ((q[near][:, None, 1:] - ring[None, :, 1:]) ** 2).sum(2).argmin(1)
        q[near] += moved[by] * np.clip(1 - (side * mid[0] - side * q[near, 0]) / .045, 0, 1)[:, None] * .7
    return q[one]


def main(people, body, out):
    f = File(people); names, at = f.skin(0); to = grown(at)
    if max(np.abs(to[n] - at[n]).max() for n in names) < 1e-4:
        print('already fitted'); return
    d = File(body); mesh = max(d.g['meshes'], key=lambda m: d.g['accessors'][m['primitives'][0]['attributes']['POSITION']]['count'])
    a = mesh['primitives'][0]; dn, dat = d.skin(0); tri = d.read(a['indices']).astype(int).reshape(-1, 3)
    dto = {n: to[n] if n in to else p for n, p in dat.items()}
    dummy = move(d.read(a['attributes']['POSITION']), d.read(a['attributes']['JOINTS_0']).astype(int),
                 d.read(a['attributes']['WEIGHTS_0']), dn, dat, dto, BUILD)
    dnorm = normals(dummy, tri)
    mans = [n for n in f.g['nodes'] if 'mesh' in n and not n['name'].startswith('W_')]
    jacket = None
    for node in sorted(mans, key=lambda n: n['name'] != 'Jacket'):
        a = f.g['meshes'][node['mesh']]['primitives'][0]; t = a['attributes']; tri = f.read(a['indices']).astype(int).reshape(-1, 3)
        p = f.read(t['POSITION']); n0 = f.read(t['NORMAL']); b = f.read(t['JOINTS_0']).astype(int); w = f.read(t['WEIGHTS_0'])
        q = move(p, b, w, names, at, to); far = 0
        if node['name'] in ('Jacket', 'TrousersFull', 'TrousersStraight', 'TrousersFitted'):
            q0 = q; q, far = pushed(q, tri, dummy, dnorm, to['upperarm_l'][1])
            if node['name'] == 'Jacket':
                q = hemmed(q, tri)
                jacket = q0, q - q0, normals(q, tri)
        elif node['name'] in OVER:      # what is worn over the jacket goes out with it
            by = nearest(q, jacket[0]); q = q + jacket[1][by]
            if node['name'] == 'Collar':      # its points lie on the chest, they stood 35 mm off it
                on = jacket[0] + jacket[1]; by = nearest(q, on); out_ = ((q - on[by]) * jacket[2][by]).sum(1)
                q = q - jacket[2][by] * (np.maximum(out_ - .010, 0) * .8 * np.clip((q[:, 2] - .02) / .03, 0, 1) * np.clip((to['neck_01'][1] - q[:, 1]) / .02, 0, 1))[:, None]
        # turn the old normals as the faces under them turned: folds stay
        n1, n2 = normals(p, tri), normals(q, tri)
        n = n0 + (n2 - n1); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        f.write(t['POSITION'], q); f.write(t['NORMAL'], n)
        print('%-17s %5d points, body pushed at most %.0f mm' % (node['name'], len(q), far * 1000))
    i = f.g['skins'][0]['inverseBindMatrices']; m = f.read(i).reshape(-1, 4, 4).transpose(0, 2, 1)
    r = np.linalg.inv(m)
    for k, n in enumerate(names): r[k][:3, 3] = to[n]
    f.write(i, np.linalg.inv(r).transpose(0, 2, 1).reshape(-1, 16))
    f.save(out)


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else sys.argv[1])
