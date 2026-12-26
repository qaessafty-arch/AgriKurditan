"""Builds the bodies and clothes of Rojan's people (assets/characters/people).
  python3 build_people.py drape  jacket|full|straight|fitted ASSETS SKELETON WORK
  python3 build_people.py finish ASSETS SKELETON WORK FABRIC_DIR OUT MEN
Needs the bpy module (Blender as a Python package) and numpy, Pillow.
ASSETS: ara3d-data's assets folder (CC0); SKELETON: the game skeleton's rest
pose as json (dump_skeleton.gd). `drape` is the slow part and only saves its
result in WORK; `finish` adds seams, boots and gear, bakes the textures and
writes people.glb. MEN is the men's heads' texture (build_heads.py): the hands
are added below the heads.
"""
import sys, os, json, math
import numpy as np
import people_body as pb
from people_body import sm


def body(assets, skel):
    b = pb.Body(assets, pb.frame(json.load(open(skel))), pb.MAN)
    # broad at the chest, narrow at the waist
    p = b.p; x, y = np.abs(pb.classic(p)[:, 0]), p[:, 1]
    mid = 1 - sm(.17, .26, x); chest = sm(1.14, 1.30, y) * (1 - sm(1.46, 1.52, y)) * mid
    waist = np.exp(-((y - 1.05) / .10) ** 2) * mid
    p[:, 0] *= 1 + .05 * chest - .06 * waist
    p[:, 2] = -.045 + (p[:, 2] + .045) * (1 + .05 * chest - .05 * waist)
    return b


JACKET = lambda q: (lambda p: (np.abs(p[:, 0]) < .610) & (p[:, 1] > .84) & ((p[:, 1] < 1.485) | ((np.abs(p[:, 0]) > .08) & (p[:, 1] < 1.56))))(pb.classic(q))
LEGS = lambda p: (np.abs(p[:, 0]) < .35) & (p[:, 1] < 1.07) & (p[:, 1] > .10)


# half the width of a trouser leg at seven heights from ankle to hip
CUTS = {
    'full': [.068, .072, .098, .112, .126, .136, .124],      # wide at the thigh, gathered at the ankle over the boot
    'straight': [.066, .072, .084, .092, .100, .110, .115],
    'fitted': [.062, .064, .070, .082, .128, .134, .12],     # full to the knee, close below
}


def level(o, p):
    """Cut edges run straight round the body, not along its own rings."""
    import people_cloth as pc
    e = np.empty(len(o.data.loops), int); o.data.loops.foreach_get('edge_index', e)
    n = np.bincount(e, minlength=len(o.data.edges))
    rim = np.unique(pc.edges(o)[n == 1]); r = np.zeros(len(p), bool); r[rim] = True
    x, y = np.abs(p[:, 0]), p[:, 1]
    cuff = r & (x > .55); p[cuff, 0] = np.sign(p[cuff, 0]) * (.604 + pb.SHOULDER)
    for lo, hi, at in ((.05, .3, .122), (.7, .98, .858), (.99, 1.15, 1.06)):
        k = r & ~cuff & (y > lo) & (y < hi); p[k, 1] = at
    return p


def modest(b):
    """Smooths the hips the trousers hang from."""
    p = b.p; f = b.faces[b.skin]
    k = (np.abs(p[:, 0]) < .085) & (p[:, 1] > .78) & (p[:, 1] < 1.0); k[13380:] = False
    e = np.unique(np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 3]], f[:, [3, 0]]]), 1), axis=0); e = e[e[:, 0] != e[:, 1]]
    c = np.zeros(len(p)); np.add.at(c, e[:, 0], 1); np.add.at(c, e[:, 1], 1)
    for _ in range(60):
        s = np.zeros_like(p); np.add.at(s, e[:, 0], p[e[:, 1]]); np.add.at(s, e[:, 1], p[e[:, 0]])
        p[k] = (s / np.maximum(c, 1)[:, None])[k]


def spanned(q, torso):
    """How far cloth hangs from the body's middle: it bridges every hollow,
    down the body and round it. Returns q with the torso pushed out to that."""
    A, Y = 48, np.linspace(.84, 1.46, 32)
    x, z = q[torso, 0], q[torso, 2] + .03
    a = np.arctan2(z, x); r = np.hypot(x, z); y = q[torso, 1]
    R = np.zeros((len(Y), A))
    ai = np.mod(np.round(a / (2 * np.pi) * A).astype(int), A); yi = np.clip(np.round((y - Y[0]) / (Y[1] - Y[0])).astype(int), 0, len(Y) - 1)
    np.maximum.at(R, (yi, ai), r)
    def hull(v, t):      # upper envelope of v over t
        keep = []
        for i in range(len(v)):
            while len(keep) > 1 and (v[keep[-1]] - v[keep[-2]]) * (t[i] - t[keep[-2]]) <= (v[i] - v[keep[-2]]) * (t[keep[-1]] - t[keep[-2]]): keep.pop()
            keep.append(i)
        return np.interp(t, t[keep], v[keep])
    th = np.arange(A) / A * 2 * np.pi
    for j in range(len(Y)):
        k = R[j] > 0; R[j] = np.interp(th, th[k], R[j][k], period=2 * np.pi) if k.any() else 0
        d = np.cos(th[:, None] - th[None]); h = (R[j][:, None] * d).max(0)      # support of the row's shape
        R[j] = np.where(d > .2, h[:, None] / np.maximum(d, .2), 9).min(0)      # and the convex shape it bounds
    low = Y < 1.36
    for i in range(A): R[low, i] = hull(R[low, i], Y[low])
    f = np.mod(a / (2 * np.pi), 1) * A; i0 = f.astype(int) % A; t = f - np.floor(f)
    g = np.clip((y - Y[0]) / (Y[1] - Y[0]), 0, len(Y) - 1.001); j0 = g.astype(int); s = g - j0
    want = (R[j0, i0] * (1 - t) + R[j0, (i0 + 1) % A] * t) * (1 - s) + (R[j0 + 1, i0] * (1 - t) + R[j0 + 1, (i0 + 1) % A] * t) * s
    k = (1 - sm(1.26, 1.40, y)) * (.25 + .75 * sm(1.08, 1.24, y))
    n = np.maximum(r, r + (want - r) * k)
    out = q.copy(); out[torso, 0] = x / r * n; out[torso, 2] = z / r * n - .03
    return out


def drape(which, assets, skel, work):
    import bpy, people_cloth as pc
    bpy.ops.wm.read_factory_settings(use_empty=True)
    b = body(assets, skel)
    modest(b)
    col = pc.make('body', b.p, b.faces[b.skin])
    if which == 'jacket':
        o, w, ids = pc.part_of(b, JACKET, 'jacket')
        p = level(o, pc.points(o)); pc.put(o, p)
        n = pc.normals(o); n = pc.smooth(o, n, 12); n /= np.linalg.norm(n, axis=1, keepdims=True)
        c = pb.classic(p); x, y = np.abs(c[:, 0]), p[:, 1]
        arm = sm(.17, .24, x)
        ease = .010 + .004 * arm + .008 * sm(1.14, 1.3, y) * (1 - arm) + .012 * (1 - sm(.92, 1.03, y))
        ease = np.where((y > 1.45) & (x < .13), .009, ease)
        # the cloth bridges the chest's hollows and is drawn in at the waist
        q = p + n * ease[:, None]
        q = spanned(q, x < .17)
        # the wrist is a round opening, narrower than the ball of the thumb
        d = q[:, 1:] - [1.418, -.054]; r = np.maximum(np.linalg.norm(d, axis=1), 1e-6); k = sm(.48, .57, x)
        q[:, 1:] = [1.418, -.054] + d * ((1 - k) + k * .037 / r)[:, None]
        q = pc.smooth(o, q, 3)
        rest = {'rx': c[:, 0], 'ry': p[:, 1], 'rz': p[:, 2]}
        frames, kw = 20, dict(gravity=.3, grow=.085, stiff=12, bend=.12, quality=5)
    else:
        full = which == 'full'
        o, w, ids = pc.part_of(b, LEGS, 'trousers')
        p = level(o, pc.points(o)); pc.put(o, p); y = p[:, 1]
        c = pb.classic(p); s = np.sign(p[:, 0]); cx, cz = (.111 + pb.HIP) * s, -.045
        d = np.stack([p[:, 0] - cx, p[:, 2] - cz], 1); r = np.linalg.norm(d, axis=1); u = d / np.maximum(r, 1e-6)[:, None]
        leg = 1 - sm(.74, .9, y)
        want = np.interp(y, [.10, .14, .22, .35, .55, .75, .9], CUTS[which])
        want = np.minimum(want, (.105 + pb.HIP) / np.maximum(np.clip(-u[:, 0] * s, 0, 1), .01))
        rr = r + (np.maximum(want, r + .016) - r) * leg
        q = p.copy(); q[:, 0] = cx + u[:, 0] * rr; q[:, 2] = cz + u[:, 1] * rr
        q += pc.normals(o) * ((1 - leg) * .018)[:, None]
        # the seat hangs low between the legs
        q[:, 1] -= (.085 if full else .02) * np.exp(-(p[:, 0] / .06) ** 2) * np.exp(-((y - .86) / .07) ** 2)
        q = pc.smooth(o, q, 3)
        rest = {'rx': c[:, 0], 'ry': p[:, 1], 'rz': p[:, 2]}
        frames, kw = 36, dict(gravity=1.0, grow=.07 if full else .06, stiff=10, bend=.35, quality=6)
    for k, a in rest.items(): pc.attribute(o, k, a)
    pc.put(o, q)
    pc.subdivide(o, 2)
    rx, ry = pc.read(o, 'rx'), pc.read(o, 'ry')
    if which == 'jacket':
        pin = np.maximum(sm(1.44, 1.47, ry) * (1 - sm(.11, .16, np.abs(rx))), sm(.580, .592, np.abs(rx)))
        pin = np.maximum(pin, .4 * np.exp(-((ry - 1.04) / .03) ** 2) * (np.abs(rx) < .2))
    else:
        pin = np.maximum(sm(1.0, 1.04, ry), 1 - sm(.115, .14, ry))
    q = pc.drape(o, col, pin, frames=frames, **kw)
    pc.put(o, q)
    bpy.data.objects.remove(col)
    os.makedirs(work, exist_ok=True)
    np.savez(work + which + '.npz', ids=ids, low=len(ids))
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(work + which + '.blend'))
    print('draped', which, len(q))


if __name__ == '__main__':
    if sys.argv[1] == 'drape':
        drape(sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5].rstrip('/') + '/')
    else:
        import people_finish
        d = [a.rstrip('/') + '/' for a in sys.argv[4:7]]
        people_finish.finish(body(sys.argv[2], sys.argv[3]), pb.Body(sys.argv[2], sys.argv[3], pb.WOMAN), *d, sys.argv[7])
