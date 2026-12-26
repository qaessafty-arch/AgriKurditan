"""Keeps the men's necks inside their collars. Run after build_heads.py.

fit_necks.py MEN_HEADS_GLB

MakeHuman's shoulders begin where the heads are cut, so a corner of them was
left at each side of the neck: 8 to 10 cm out at 1.51 m, where the collar
opens 7.5 cm. Points that far out are brought in towards the neck's middle, and the edge the
cut left up there goes down inside the collar with the rest of the neck's foot.
A second run changes nothing. Needs numpy alone.
"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fit_men import File, normals

HEIGHT = [1.490, 1.500, 1.512, 1.526, 1.542, 1.560]      # m, the library's
WIDE = [.066, .068, .070, .070, .073, .200]              # from the middle to each side
FOOT = 1.462
f = File(sys.argv[1]); women = ('woman', 'matron')
for m in f.g['meshes']:
    if m['name'] in women: continue
    p = m['primitives'][0]; a = p['attributes']; t = f.read(p['indices']).astype(int).reshape(-1, 3)
    v, n = f.read(a['POSITION']), f.read(a['NORMAL'])
    most = np.where(v[:, 1] < HEIGHT[0], 9, np.interp(v[:, 1], HEIGHT, WIDE)); k = np.minimum(1, most / np.maximum(np.abs(v[:, 0]), 1e-6))
    q = v.copy(); q[:, 0] *= k; q[:, 2] = -.036 + (v[:, 2] + .036) * k
    # the open edge: sides used by one triangle only, points in one place counted as one
    _, one = np.unique(np.round(v, 5), axis=0, return_inverse=True); one = one.ravel(); w = one[t]
    sides = {(x[i], x[(i + 1) % 3]) for x in w for i in range(3)}; open_ = {i for e in sides if (e[1], e[0]) not in sides for i in e}
    edge = np.isin(one, list(open_)) & (v[:, 1] > FOOT + .001) & (v[:, 1] < 1.545) & (v[:, 2] < .045)
    r = np.hypot(q[edge, 0], q[edge, 2] + .036); g = np.minimum(1, .059 / r)
    q[edge] = np.stack([q[edge, 0] * g, np.full(edge.sum(), FOOT), (q[edge, 2] + .036) * g - .036], 1)
    print(m['name'], 'edge points', edge.sum(), v[edge, 1].round(3).min() if edge.any() else '', v[edge, 1].round(3).max() if edge.any() else '')
    if np.abs(q - v).max() < 1e-4: print(m['name'], 'fits already'); continue
    n2 = n + normals(q, t) - normals(v, t); n2 /= np.maximum(np.linalg.norm(n2, axis=1, keepdims=True), 1e-9)
    f.write(a['POSITION'], q); f.write(a['NORMAL'], n2)
    print(m['name'], (np.abs(v - q).max(1) > 1e-4).sum(), 'points moved by at most %.0f mm' % (np.abs(v - q).max() * 1000))
f.save(sys.argv[1])
