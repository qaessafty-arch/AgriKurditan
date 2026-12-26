"""Builds Rojan's hare (assets/rojan/herd): shape, skeleton and textures.
  python3 build_hare.py WORK OUT
Needs what build_herd.py needs. Made here from a brown hare's proportions: no
scan, no photograph, no outside model. The back stands 1.0 high here; the game
(HareBody) scales it to 0.29 m. Nose towards -Y, Z up, x mirrored."""
import sys, os
import numpy as np
import horse_body as hb
from horse_body import sm, smin, egg, limb

STEP = .0085
LO, HI = np.array([0, -1.22, -.012]), np.array([.40, 1.04, 1.78])
V = lambda *a: np.array(a, float)
# y, back, belly, half width, squareness, height of the widest place
TRUNK = [[-.58, .70, .62, .03, 2, .5], [-.52, .81, .50, .110, 2, .45], [-.36, .87, .41, .155, 2, .42], [-.14, .91, .37, .180, 2, .42], [.10, .97, .355, .200, 2.05, .42],
         [.34, 1.02, .37, .215, 2.05, .44], [.54, 1.00, .42, .205, 2, .46], [.70, .90, .47, .160, 2, .5], [.81, .76, .55, .090, 2, .5], [.86, .69, .62, .02, 2, .5]]
J = dict(shoulder=V(.080, -.42, .62), elbow=V(.092, -.30, .42), wrist=V(.082, -.36, .135), paw=V(.082, -.385, .040), ftoe=V(.082, -.50, .020),
         hip=V(.090, .50, .74), knee=V(.165, .24, .44), hock=V(.130, .66, .175), ball=V(.130, .36, .042), htoe=V(.130, .22, .024))
POLL, PITCH = (-.70, 1.04), .40
EYE, BALL = V(.071, .150, .026), .031
EAR = dict(b=V(.036, .000, .070), a=V(.20, -.46, .86), n=.56, w=.062)


def to_head(p):
    c, s = np.cos(PITCH), np.sin(PITCH); y, z = p[..., 1] - POLL[0], p[..., 2] - POLL[1]
    return np.stack([p[..., 0], -y * c - z * s, -y * s + z * c], -1)


def from_head(q):
    c, s = np.cos(PITCH), np.sin(PITCH); q = np.array(q, float)
    return np.stack([q[..., 0], POLL[0] - q[..., 1] * c - q[..., 2] * s, POLL[1] - q[..., 1] * s + q[..., 2] * c], -1)


def ear_axes():
    a = EAR['a'] / np.linalg.norm(EAR['a']); f = V(.75, .60, .10); f -= a * (f @ a); f /= np.linalg.norm(f)
    return a, np.cross(a, f), f


def head(p):
    q = to_head(p); E = lambda c, r, pitch=0: egg(q, c, r, 0, pitch)
    d = E((0, .085, .000), (.086, .135, .098))
    d = smin(d, limb(q, [((0, .14, -.010), .078, .92), ((0, .23, -.026), .062, .92), ((0, .295, -.040), .046, 1.0)]), .035)
    d = smin(d, E((.040, .120, -.046), (.040, .085, .055)), .03)                          # cheek
    d = smin(d, E((.020, .285, -.052), (.030, .036, .030)), .015)                           # lips
    d = smin(d, E((.000, .315, -.024), (.018, .018, .015)), .012)                            # nose
    d = -smin(-d, np.maximum(np.abs(q[..., 0]) - .003, np.maximum(np.abs(q[..., 2] + .055) - .018, .298 - q[..., 1])), .005)      # the split lip
    d = smin(d, E((.062, .150, .058), (.022, .046, .014), 4), .018)                          # brow
    d = -smin(-d, E((.094, .150, .026), (.020, .040, .034)), .012)
    e = np.linalg.norm(q - EYE, axis=-1); d = np.minimum(d, e - BALL)
    d = smin(d, np.maximum(e - BALL - .0045, -(np.abs(q[..., 2] - EYE[2]) - .0225 + 6 * (q[..., 1] - EYE[1]) ** 2)), .008)
    a, side, f = ear_axes(); r = q - EAR['b']; t = (r @ a) / EAR['n']; u, v = r @ side, r @ f
    prof = EAR['w'] * np.clip(np.sin(np.pi * np.clip(t, 0, 1) ** .70), .02, 1) ** .62 * (.62 + .38 * sm(.05, .45, t))
    cup = v - .42 * u ** 2 / EAR['w'] + .010 - .05 * (t - .5) ** 2
    ear = np.maximum(np.maximum(np.abs(u) - prof, np.abs(cup) - .0125), np.maximum(-t, t - 1) * EAR['n']) * .75
    ear = smin(ear, limb(q, [(EAR['b'] - a * .02, .034, 1), (EAR['b'] + a * .10, .021, 1)]), .02)
    return smin(d, ear, .025)


def body(p):
    hb.TRUNK = np.array(TRUNK, float); d = hb.trunk(p); j = J
    d = smin(d, limb(p, [((0, -.42, .70), .150, .85), ((0, -.56, .84), .122, .86), ((0, -.67, .96), .098, .9)]), .09)
    d = smin(d, egg(p, (.090, -.38, .58), (.062, .105, .165), 0, 18), .05)                    # shoulder
    d = smin(d, egg(p, (.125, .42, .62), (.092, .215, .265), 0, 26), .06)                      # thigh
    d = smin(d, limb(p, [(j['elbow'] + [0, 0, .06], .062, .8), (j['elbow'] + [0, -.01, -.06], .046, .8), (j['wrist'] + [0, .012, .07], .030, .9), (j['wrist'], .029, 1), (j['paw'], .034, 1.05)], .014), .05)
    d = smin(d, egg(p, (.082, -.435, .032), (.036, .078, .030)), .02)
    d = smin(d, limb(p, [(j['knee'] + [-.01, .03, .02], .090, .7), (j['knee'] + (j['hock'] - j['knee']) * .4, .064, .7), (j['hock'] + [0, -.035, .03], .035, .9), (j['hock'], .038, .95)], .014), .06)
    d = smin(d, limb(p, [(j['hock'] + [0, .012, -.01], .038, .95), (j['hock'] * .5 + j['ball'] * .5, .036, 1.05), (j['ball'], .038, 1.15), (j['htoe'], .030, 1.15)], .014), .03)
    d = smin(d, limb(p, [((0, .80, .72), .050, 1), ((0, .90, .78), .062, .9), ((0, .975, .86), .030, .9)]), .04)
    d = smin(d, head(p), .045)
    on = sm(.12, .35, p[..., 2]) * sm(-.80, -.62, p[..., 1])
    d = d - on * (.004 + .006 * N(p * [1, .35, .8], 60, 5))
    return np.maximum(d, -p[..., 2])


def N(p, f, seed):
    from herd_body import N as n
    return n(p, f, seed)


def _slab(i):
    ax = [np.arange(l, h, STEP) for l, h in zip(LO, HI)]; ax[0] = ax[0][i:i + 4]
    return body(np.stack(np.meshgrid(*ax, indexing='ij'), -1))


def shape():
    from multiprocessing import Pool
    from skimage.measure import marching_cubes
    from scipy.ndimage import gaussian_filter, label
    n = len(np.arange(LO[0], HI[0], STEP))
    with Pool(4) as pool: d = np.concatenate(pool.map(_slab, range(0, n, 4)), 0)
    d = np.concatenate([d[:0:-1], d]).astype(np.float32); d = gaussian_filter(d, .6)
    ins, _ = label(d < 0); big = np.bincount(ins.ravel())[1:].argmax() + 1; d = np.where((ins > 0) & (ins != big), .01, d)
    v, f, _, _ = marching_cubes(d, 0, spacing=(STEP,) * 3); v += [-(n - 1) * STEP, LO[1], LO[2]]
    return v, f[:, ::-1]


def bones():
    H = lambda *q: tuple(from_head(q)); a, _, _ = ear_axes(); eb = EAR['b']; et = eb + a * EAR['n']; em = eb + a * EAR['n'] * .45
    B = {'root': [(0, .1, 0), (0, .1, .2), None], 'spine': [(0, .16, .72), (0, -.16, .70), 'root'], 'chest': [(0, -.16, .70), (0, -.44, .72), 'spine'],
         'pelvis': [(0, .16, .72), (0, .60, .76), 'root'], 'neck': [(0, -.44, .72), H(0, .01, -.03), 'chest'], 'head': [H(0, .01, -.03), H(0, .30, -.04), 'neck'],
         'tail': [(0, .78, .71), (0, .98, .87), 'pelvis']}
    for s, m in (('L', 1), ('R', -1)):
        q = lambda n: tuple(J[n] * [m, 1, 1]); e = lambda v: tuple(from_head(v) * [m, 1, 1])
        B.update({'ear' + s: [e(eb), e(em), 'head'], 'tip' + s: [e(em), e(et), 'ear' + s], 'arm' + s: [q('shoulder'), q('elbow'), 'chest'], 'fore' + s: [q('elbow'), q('wrist'), 'arm' + s], 'paw' + s: [q('wrist'), q('ftoe'), 'fore' + s],
                  'thigh' + s: [q('hip'), q('knee'), 'pelvis'], 'shank' + s: [q('knee'), q('hock'), 'thigh' + s], 'foot' + s: [q('hock'), q('htoe'), 'shank' + s]})
    return B


FAT = dict(spine=.22, chest=.20, pelvis=.22, neck=.13, head=.12, tail=.06, ear=.05, tip=.05, arm=.075, fore=.045, paw=.04, thigh=.12, shank=.065, foot=.042)


def weights(ob, B):
    names = list(B); v = np.array([x.co for x in ob.data.vertices]); W = np.zeros((len(v), len(names)))
    for i, n in enumerate(names):
        k = n[:-1] if n[-1] in 'LR' else n
        if k == 'root': continue
        a, b = np.array(B[n][0], float), np.array(B[n][1], float); ab = b - a; t = np.clip(((v - a) @ ab) / (ab @ ab), 0, 1); r = np.linalg.norm(v - a - t[:, None] * ab, axis=1) / FAT[k]
        if n != k: r = r + np.where(v[:, 0] * (1 if n[-1] == 'L' else -1) < -.003, 9, 0) + sm(.04, 0, np.abs(v[:, 0])) * (k not in ('ear', 'tip')) * 1.2
        W[:, i] = np.exp(-(r * 1.5) ** 2 * 1.4) + 1e-7 / (1 + r)
    W /= W.sum(1, keepdims=True); q = v.copy(); q[:, 0] = np.abs(q[:, 0]); h = to_head(q)
    # the ears are the ears', the face is the head's
    for s, m in (('L', 1), ('R', -1)):
        a, _, _ = ear_axes(); t = ((h - EAR['b']) @ a) / EAR['n']; on = (t > .10) & (v[:, 0] * m > 0) & (h[:, 2] > .09); W[on] = 0; k = sm(.32, .58, t[on]); W[np.nonzero(on)[0], names.index('ear' + s)] = 1 - k; W[np.nonzero(on)[0], names.index('tip' + s)] = k
    face = (h[:, 1] > .06) & (v[:, 1] < -.6); W[face] = 0; W[face, names.index('head')] = 1
    e = np.array([x.vertices[:] for x in ob.data.edges]); free = (h[:, 1] < .10) & (h[:, 2] < .10)
    for _ in range(6):
        S = np.zeros_like(W); c = np.zeros(len(W)); np.add.at(S, e[:, 0], W[e[:, 1]]); np.add.at(S, e[:, 1], W[e[:, 0]]); np.add.at(c, e.ravel(), 1); W[free] = W[free] * .5 + .5 * (S / np.maximum(c, 1)[:, None])[free]
    W[W < .03] = 0; o = np.argsort(-W, axis=1)[:, 4:]; np.put_along_axis(W, o, 0, 1); W /= W.sum(1, keepdims=True)
    for i, n in enumerate(names):
        g = ob.vertex_groups.new(name=n)
        for k in np.nonzero(W[:, i])[0]: g.add([int(k)], float(W[k, i]), 'REPLACE')


def paint(pos, ao, n3):
    c = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255; mix = lambda a, b, t: a + (b - a) * np.clip(t, 0, 1)[..., None]
    x, y, z = np.abs(pos[..., 0]), pos[..., 1], pos[..., 2]; q = pos.copy(); q[..., 0] = x; h = to_head(q); u, w = h[..., 1], h[..., 2]
    big, mid, tick = n3(pos, 5, 1), n3(pos, 26, 2), n3(pos * [1, .35, 1.1], 210, 3); one = np.ones(pos.shape); a, _, f = ear_axes(); r = h - EAR['b']; t = (r @ a) / EAR['n']; ear = (t > .06) & (w > .085) & (y < -.45); face = (u > -.02) & (y < -.55) & ~ear
    col = one * c('6f5a40'); col = mix(col, c('806749'), .4 + .5 * big); col = mix(col, c('3a2c1f'), sm(.0, .6, tick) * .75 * sm(.40, .75, z)); col = mix(col, c('826443'), sm(.62, .42, z) * .55)
    col = mix(col, c('8c8172'), sm(.36, .60, y) * sm(.60, .85, z) * .45)                            # a greyer rump
    under = sm(.47, .39, z) * sm(.15, .08, x) * (np.abs(y - .02) < .60); col = mix(col, c('dcd2c0'), under)
    col = mix(col, c('8f7150'), sm(.30, .10, z) * .7); col = mix(col, c('86683f'), sm(-.44, -.56, y) * sm(.90, .72, z) * .6)
    eye = np.linalg.norm(h - EYE, axis=-1); col = mix(col, c('cdb794'), face * np.exp(-((eye - .050) / .016) ** 2) * .75); col = mix(col, c('d6c7ab'), face * sm(-.050, -.080, w) * sm(-.17, -.12, w) * .8); col = mix(col, c('6e5438'), face * sm(.24, .30, u) * sm(-.06, -.03, w) * .6); col = mix(col, c('8d6a60'), face * sm(.312, .322, u) * (w > -.042))
    side = r @ f; col = np.where(ear[..., None], mix(mix(one * c('8a6b48'), c('c9ab8d'), sm(.75, .45, ao) * .8), c('17120e'), sm(.80, .90, t)), col)
    col = np.where((y > .84)[..., None], mix(one * c('e4dccd'), c('1d1814'), sm(.80, .88, z - .55 * (y - .90))), col)
    col = col * (1 + .10 * mid + .12 * tick)[..., None]; rough = .88 + .04 * tick
    ball = (eye < BALL + .0012) & face & (x > .06); iris = np.linalg.norm((h - EYE)[..., 1:], axis=-1); col = np.where(ball[..., None], mix(one * c('8a5a1f'), c('0c0806'), sm(.0165, .0140, iris)), col); col = mix(col, c('1a130d'), face * (~ball) * sm(BALL + .008, BALL + .002, eye)); rough = np.where(ball, .10, rough)
    return np.clip(col * (.62 + .38 * ao)[..., None], 0, 1), np.stack([ao, np.clip(rough, .05, 1), rough * 0], -1)


def build(work, out):
    import bpy
    from PIL import Image
    from horse_dress import mesh, pick, bake, n3
    size = 1024; os.makedirs(work, exist_ok=True); v, f = shape(); bpy.ops.wm.read_factory_settings(use_empty=True)
    fine = mesh('fine', v, f); low = mesh('Hare', v, f, 5200); mat = bpy.data.materials.new('Hare'); mat.use_nodes = True; low.data.materials.append(mat)
    pick(low); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.25, island_margin=.004, area_weight=.3); bpy.ops.object.mode_set(mode='OBJECT')
    b = bake(low, [fine], work, size, None); ao = np.clip(b['ao'][..., 0], 0, 1); n = b['normal'] * 2 - 1
    g = n3(b['pos'] * [1, .3, 1.2], 230, 21) * .30; n[..., 0] -= np.clip(np.gradient(g, axis=1), -.3, .3) * .4; n[..., 1] -= np.clip(np.gradient(g, axis=0), -.3, .3) * .4
    n[(np.linalg.norm(b['normal'], axis=-1) < .1) | (n[..., 2] < .30)] = [0, 0, 1]; n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9
    col, orm = paint(b['pos'], ao, n3)
    for nm, a in (('T_Hare', col), ('T_Hare_Normal', n * .5 + .5), ('T_Hare_ORM', orm)):
        Image.fromarray((np.clip(a[::-1], 0, 1) * 255 + .5).astype('uint8')).resize((512, 512), Image.LANCZOS).save('%s/%s.webp' % (out, nm), quality=93, method=6)
    bpy.data.objects.remove(fine); B = bones(); bpy.ops.object.armature_add(); arm = bpy.context.object; arm.name = 'Rig'; bpy.ops.object.mode_set(mode='EDIT'); eb = arm.data.edit_bones; eb.remove(eb[0])
    for nm, (a, t, up) in B.items():
        e = eb.new(nm); e.head = a; e.tail = t
        if up: e.parent = eb[up]
    bpy.ops.object.mode_set(mode='OBJECT'); weights(low, B); low.parent = arm; low.modifiers.new('a', 'ARMATURE').object = arm
    bpy.ops.export_scene.gltf(filepath=out + '/hare.glb', export_format='GLB', export_animations=False, export_materials='NONE', export_tangents=False, export_yup=True)
    low.data.calc_loop_triangles(); print('hare', len(low.data.loop_triangles), 'triangles')


if __name__ == '__main__':
    build(*sys.argv[1:3])
