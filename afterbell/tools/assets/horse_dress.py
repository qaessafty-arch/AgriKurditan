"""Everything on the horse's shape (horse_body.py): saddle, blanket, bridle,
mane and tail, the skeleton and its weights, and the painted textures. One
material for coat and tack, one for hair, so the horse is two draws."""
import os
import numpy as np
import bpy
from mathutils import Vector
import horse_body as hb
from horse_body import sm, J, SHORT

TRIS, SIZE = 13000, 2048
back = lambda y: y - SHORT * sm(-.28, .30, np.asarray(y, float))     # places behind the elbow, once shortened
P = lambda k: np.array([J[k][0], float(back(J[k][1])), J[k][2]])
# bone: [head, tail, parent]
BONES = {
    'root': [(0, 0, 0), (0, 0, .2), None],
    'pelvis': [(0, .32, 1.34), (0, .60, 1.33), 'root'],
    'spine1': [(0, .32, 1.34), (0, .06, 1.31), 'root'],
    'spine2': [(0, .06, 1.31), (0, -.22, 1.32), 'spine1'],
    'chest': [(0, -.22, 1.32), (0, -.50, 1.30), 'spine2'],
    'neck1': [(0, -.48, 1.36), (0, -.64, 1.52), 'chest'],
    'neck2': [(0, -.64, 1.52), (0, -.78, 1.66), 'neck1'],
    'neck3': [(0, -.78, 1.66), (0, -.90, 1.77), 'neck2'],
    'head': [(0, -.90, 1.77), (0, -1.15, 1.45), 'neck3'],
    'jaw': [(0, -.93, 1.60), (0, -1.11, 1.43), 'head'],
    'tail1': [(0, .72, 1.34), (0, .80, 1.27), 'pelvis'],
    'tail2': [(0, .80, 1.27), (0, .84, 1.08), 'tail1'],
    'tail3': [(0, .84, 1.08), (0, .85, .85), 'tail2'],
    'tail4': [(0, .85, .85), (0, .85, .58), 'tail3'],
}
for s, m in (('L', 1), ('R', -1)):
    q = lambda k: tuple(P(k) * [m, 1, 1])
    at = lambda *v: (v[0] * m, v[1], v[2])
    BONES.update({
        'ear' + s: [at(.045, -.905, 1.79), at(.066, -.955, 1.89), 'head'],
        'shoulder' + s: [at(.10, -.34, 1.42), q('shoulder'), 'chest'], 'arm' + s: [q('shoulder'), q('elbow'), 'shoulder' + s],
        'fore' + s: [q('elbow'), q('knee'), 'arm' + s], 'fcannon' + s: [q('knee'), q('ffet'), 'fore' + s],
        'fpastern' + s: [q('ffet'), q('fcor'), 'fcannon' + s], 'fhoof' + s: [q('fcor'), q('ftoe'), 'fpastern' + s],
        'thigh' + s: [q('hip'), q('stifle'), 'pelvis'], 'gaskin' + s: [q('stifle'), q('hock'), 'thigh' + s],
        'hcannon' + s: [q('hock'), q('hfet'), 'gaskin' + s], 'hpastern' + s: [q('hfet'), q('hcor'), 'hcannon' + s],
        'hhoof' + s: [q('hcor'), q('htoe'), 'hpastern' + s]})
KIND = dict(coat=0, leather=1, dark=2, cloth=3, metal=4)


def axes(shape):
    n = (shape[0] - 1) // 2
    return [(np.arange(shape[0]) - n) * hb.STEP] + [hb.LO[i] + np.arange(shape[i]) * hb.STEP for i in (1, 2)]


def tack(d):
    """[(kind, distance field)]: straps and pads are the body's own surface
    moved outwards and cut by planes, so they lie on it."""
    x, y, z = np.meshgrid(*axes(d.shape), indexing='ij')
    ax = np.abs(x)
    slab = lambda c, w: np.abs(c) - w
    cut = lambda off, *k: np.maximum.reduce([d - off, -(d + .004), *k])
    out = []
    # blanket and saddle; the back's own height at each y
    pad = np.maximum.reduce([slab(y - .005, .275), 1.03 + .10 * (y / .275) ** 2 - z])
    out.append(('cloth', cut(.012, pad)))
    skirt = np.maximum.reduce([slab(y + .015 + (1.45 - z) * .10, .20 - .10 * sm(1.25, 1.0, z)), .985 - z])
    leather = cut(.026, skirt)
    roll = slab(y + .175 + (1.45 - z) * .10, .030)
    leather = hb.smin(leather, cut(.046, roll, 1.08 - z, z - 1.40), .012)      # knee rolls
    top = 1.425
    ys = y; y = y - .06
    rise = top + .050 + .085 * sm(.02, -.26, y) ** 1.5 * (y < 0) + .105 * sm(-.05, .16, y) ** 1.4
    width = .085 + .075 * sm(-.22, .10, y) - .02 * sm(.12, .17, y)
    seat = np.maximum.reduce([np.sqrt((ax / width) ** 2 + .02) * .05 + (z - rise) - .010, slab(y + .065, .225), 1.33 - z, ax - width - .015])
    y = ys
    leather = hb.smin(leather, np.maximum(seat, -(d - .003)), .022)
    out.append(('leather', leather))
    return out


def straps(g):
    """Girth, breast collar, bridle and reins: flat bands laid on the body.
    `g` gives the distance to it. Returns vertices, faces, kinds."""
    V, F, K = [], [], []
    def band(pts, out, wide, w, lift, kind, close=False, thick=.0035, fixed=False, far=.45):
        """pts: middles; out: which way is off the body there; wide: across."""
        n = len(pts); rows = []
        for sgn in (-1, 1):
            base = np.array(pts, float) + np.array(wide) * w * sgn; o = np.array(out, float) + np.zeros_like(base); o /= np.linalg.norm(o, axis=1)[:, None]
            if fixed: t = np.zeros(n)
            else:
                ray = np.linspace(far, -.10, 221); q = base[:, None] + o[:, None] * ray[None, :, None]; hit = g(q.reshape(-1, 3)).reshape(n, -1) < lift
                t = np.where(hit.any(1), ray[hit.argmax(1)], 0)
                raw = t
                for _ in range(2):
                    t = np.convolve(np.r_[t[-2:], t, t[:2]] if close else np.r_[[t[0]] * 2, t, [t[-1]] * 2], [.1, .2, .4, .2, .1], 'valid')
                t = np.maximum(t, raw)
            rows.append((base + o * t[:, None], o))
        i = len(V)
        for k in range(n):
            (a, o), (b, p) = (rows[0][0][k], rows[0][1][k]), (rows[1][0][k], rows[1][1][k])
            V.extend([a, b, b + p * thick, a + o * thick])
        for k in range(n if close else n - 1):
            a, b = i + 4 * k, i + 4 * ((k + 1) % n)
            for e in range(4): F.append([a + e, a + (e + 1) % 4, b + (e + 1) % 4, b + e]); K.append(KIND[kind])
    def ring(c, v, w, lift, kind, a0=0, a1=360, n=40, **kw):
        """Round the body in the plane of x and `v` through c."""
        v = np.array(v, float); v /= np.linalg.norm(v); close = a1 - a0 == 360
        a = np.radians(np.linspace(a0, a1, n, endpoint=not close)); o = np.stack([np.sin(a), np.cos(a) * v[1], np.cos(a) * v[2]], 1)
        band(np.array(c) + 0 * o, o, np.cross([1, 0, 0], v), w, lift, kind, close, **kw)
    ring((0, -.155, 1.10), (0, .02, 1), .036, .010, 'dark', 60, 300, 44, thick=.006)
    ring((0, -.40, 1.19), (0, -1, -.26), .017, .009, 'dark', -146, 146, 52, thick=.005)
    a, b = np.array(BONES['head'][0]), np.array(BONES['head'][1]); f = (b - a) / np.linalg.norm(b - a); w = np.array([0, f[2], -f[1]])
    at = lambda u, h, x=0: a + f * u + w * h + np.array([x, 0, 0])
    ring(at(.265, -.045), w, .010, .003, 'leather', far=.11)                                  # noseband
    ring(at(.070, -.030), w, .009, .003, 'leather', -92, 92, 24, far=.13)                      # browband
    ring((0, -.86, 1.665), (0, -.40, .92), .008, .003, 'leather', 20, 340, 40, far=.165)       # throat lash
    for m in (1, -1):
        from scipy.interpolate import PchipInterpolator
        c = PchipInterpolator([.0, .07, .15, .26, .365], [-.035, -.052, -.066, -.070, -.066])
        u = np.linspace(-.002, .360, 18); band([at(k, float(c(k)), .02 * m) for k in u], [m, 0, 0], w, .008, .003, 'leather')
        # bit ring
        bit = at(.372, -.066); x = float(np.linspace(.12, 0, 121)[(g(np.stack([np.linspace(.12, 0, 121), np.full(121, bit[1]), np.full(121, bit[2])], 1)) < .009).argmax()]) * m
        n, q, i = 16, 5, len(V)
        for k in range(n):
            t = 2 * np.pi * k / n
            for e in range(q):
                p = 2 * np.pi * e / q; r = .024 + .0042 * np.cos(p); V.append(np.array([x + .0042 * np.sin(p), bit[1] + r * np.cos(t), bit[2] + r * np.sin(t)]))
        for k in range(n):
            for e in range(q): F.append([i + k * q + e, i + k * q + (e + 1) % q, i + (k + 1) % n * q + (e + 1) % q, i + (k + 1) % n * q + e]); K.append(KIND['metal'])
        # reins: hang from the bit, lie on the neck, end at the rider's hands
        p = np.array([(abs(x), bit[1] + .02, bit[2]), (.10, -.93, 1.475), (.13, -.75, 1.53), (.125, -.58, 1.575), (.085, -.45, 1.61), (.012, -.33, 1.60)])
        c = PchipInterpolator(np.linspace(0, 1, 6), p)(np.linspace(0, 1, 17)) * [m, 1, 1]
        for _ in range(30):
            dd = g(c); e = .005; gr = np.stack([g(c + h) - g(c - h) for h in np.eye(3) * e], 1); gr /= np.linalg.norm(gr, axis=1)[:, None] + 1e-9; c += gr * np.clip(.012 - dd, 0, .02)[:, None]
        band(c, [m, 0, 0], [0, .25, .97], .008, 0, 'dark', thick=.003, fixed=True)
    return V, F, K


def surface(field, tris, name):
    from skimage.measure import marching_cubes
    v, f, _, _ = marching_cubes(field, 0, spacing=(hb.STEP,) * 3)
    v += [-(field.shape[0] - 1) / 2 * hb.STEP, hb.LO[1], hb.LO[2]]
    return mesh(name, v, f[:, ::-1], tris)


def mesh(name, v, f, tris=0):
    me = bpy.data.meshes.new(name); me.from_pydata(np.asarray(v).tolist(), [], np.asarray(f).tolist())
    import bmesh
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)      # outsides out: the game draws one side
    if bm.calc_volume(signed=True) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
    me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    if tris and len(me.polygons) > tris:
        m = ob.modifiers.new('d', 'DECIMATE'); m.ratio = tris / len(me.polygons); m.use_symmetry = False
        pick(ob); bpy.ops.object.modifier_apply(modifier='d')
    return ob


def pick(*obs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]


def stirrups():
    """Leathers and irons, by hand: thin boxes under the skirt."""
    v, f, k = [], [], []
    def bar(a, b, w, t, kind):
        a, b = np.array(a, float), np.array(b, float); ax = (b - a) / np.linalg.norm(b - a)
        s = np.cross(ax, [1, 0, 0]); s = s / np.linalg.norm(s) if np.linalg.norm(s) > .1 else np.array([0, 1., 0]); n = np.cross(ax, s)
        i = len(v)
        for p in (a, b):
            for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)): v.append(p + s * w * sx + n * t * sy)
        for q in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)):
            f.append([i + e for e in q]); k.append(KIND[kind])
    for m in (1, -1):
        x = .335 * m
        bar((x * .93, -.04, 1.10), (x, -.035, .80), .012, .0025, 'leather')
        for a, b in (((x, -.090, .665), (x, -.080, .74)), ((x, -.080, .74), (x, -.035, .795)), ((x, -.035, .795), (x, .010, .74)), ((x, .010, .74), (x, .020, .665))):
            bar(a, b, .004, .007, 'metal')
        bar((x, -.090, .663), (x, .020, .663), .004, .024, 'metal')
    return v, f, k


def field(d):
    from scipy.interpolate import RegularGridInterpolator
    return RegularGridInterpolator(axes(d.shape), d, bounds_error=False, fill_value=.3)


def hair(d):
    """Cards for the mane (falling to the left), forelock and tail."""
    r = np.random.default_rng(5); x, y, z = axes(d.shape); mid = (d.shape[0] - 1) // 2
    top = lambda yy: z[np.nonzero(d[mid, int(round((yy - y[0]) / hb.STEP))] < 0)[0].max()]
    g = field(d)
    V, F, U = [], [], []
    def card(path, w0, w1, side, tile):
        i = len(V); n = len(path)
        for k, q in enumerate(path):
            t = k / (n - 1); w = w0 + (w1 - w0) * t
            for s in (-1, 1): V.append(q + side * w * s); U.append(((tile + .5 + .48 * s) / 4, 1 - t * .98 - .01))
        for k in range(n - 1): a = i + 2 * k; F.append([a, a + 1, a + 3, a + 2])
    def fall(q, vel, n, step, off, grav):
        """A lock pushed out by the body where it lies on it."""
        path = [q.copy()]
        for _ in range(n):
            vel = vel + np.array([0, 0, -grav]); vel /= np.linalg.norm(vel); q = q + vel * step
            for _ in range(3):
                e = .004; dd = float(g(q)[0])
                if dd < off:
                    gr = np.array([float((g(q + h) - g(q - h))[0]) for h in np.eye(3) * e]); gr /= np.linalg.norm(gr) + 1e-9
                    q = q + gr * (off - dd)
            path.append(q.copy())
        return np.array(path)
    ys = np.linspace(-.905, -.36, 62)
    for layer, (off, ln) in enumerate(((.008, .034), (.016, .040), (.024, .036))):
        for k, yy in enumerate(ys + r.normal(0, .003, len(ys)) + layer * .003):
            zt = top(yy) - .006; s = 1
            env = .65 + .35 * np.sin(np.pi * (k + 6) / (len(ys) + 10))
            path = fall(np.array([.002 * s, yy, zt + .004 * layer]), np.array([.85 * s, r.normal(.06, .10), .30]), 7, ln * env * r.uniform(.85, 1.15), off, .42)
            card(path, .016, .012, np.array([0, .97, .1 + r.normal(0, .15)]), r.integers(4))
    for k in range(16):                             # a root that stands up, hiding the parting
        yy = -.895 + k * .033; zt = top(yy)
        card(np.array([[0, yy, zt - .01], [.014, yy + .004, zt + .006], [.040, yy + .008, zt - .004]]), .022, .020, np.array([0, 1., .5]), r.integers(4))
    for k in range(14):                             # forelock
        q = np.array([r.uniform(-.024, .024), -.925 - r.uniform(0, .015), 0]); q[2] = z[np.nonzero(d[mid, int(round((q[1] - y[0]) / hb.STEP))] < 0)[0].max()] - .004
        card(fall(q, np.array([q[0] * 6, -1., .35]), 6, .026 * r.uniform(.8, 1.2), .006 + .0015 * (k % 4), .62), .013, .010, np.array([1., 0, 0]), r.integers(4))
    for k in range(84):                             # tail: locks from all round the dock, falling together
        t = r.random() ** .8; a = r.uniform(-np.pi, np.pi); dock = np.array([0, .665 + .165 * t, 1.395 - .23 * t ** 1.5])
        off = np.array([np.sin(a) * .036, np.cos(a) * .036, 0]); n = 9; end = r.uniform(.42, .66)
        z0, path = dock[2], []
        for m in range(n + 1):
            v = m / n; swell = 1 + 1.5 * np.sin(np.pi * min(1, v * 1.15)) ** 1.2
            back_ = .045 * np.sin(np.pi * v) + .035 * v
            path.append(np.array([off[0] * swell, dock[1] + off[1] * swell * 1.25 + back_, z0 + (end - z0) * v ** 1.12]))
        side = np.array([np.cos(a), -np.sin(a) * .9, 0]) + r.normal(0, .3, 3) * [1, 1, 0]; side /= np.linalg.norm(side)
        card(np.array(path), .024, .030 * r.uniform(.7, 1.2), side, r.integers(4))
    return V, F, U


_VOL = {}


def n3(p, f, seed):
    """Smooth noise, about -1..1, at places in space (so no seams): `f` grains a metre."""
    from scipy.ndimage import map_coordinates
    v = _VOL.setdefault(seed, np.random.default_rng(seed).uniform(-1, 1, (48, 48, 48)).astype(np.float32))
    q = np.moveaxis(p, -1, 0) * f + seed * 3.7
    return map_coordinates(v, q, order=1, mode='grid-wrap')


def paint(pos, nrm, ao, kind, hit):
    """Colour and [occlusion, roughness, metal] from where each texel is."""
    c = lambda h: (np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255)
    mix = lambda a, b, k: a + (b - a) * np.clip(k, 0, 1)[..., None]
    x, y, z = np.abs(pos[..., 0]), pos[..., 1], pos[..., 2]
    big, mid_, fine = n3(pos, 5, 1), n3(pos, 22, 2), n3(pos * [1, .22, 1.6], 420, 3)
    col = np.ones(pos.shape) * c('74391a')
    col = mix(col, c('8a5530'), sm(1.05, .85, z) * sm(-.62, -.45, y) * sm(.60, .35, y) * .7 + sm(.10, .02, x) * sm(1.0, .85, z) * .5)     # belly
    col = mix(col, c('4c220f'), sm(1.28, 1.44, z) * sm(.16, .02, x) * .75)                       # a darker back
    col = mix(col, c('83502c'), np.exp(-((y - .27) / .13) ** 2 - ((z - 1.12) / .16) ** 2) * .6)  # flank
    col = mix(col, c('7a4727'), np.clip(n3(pos, 26, 7) * 2.2 - .2, 0, 1) * sm(.9, 1.1, z) * (y > -.45) * .35)      # dapples
    col = col * (1 + .10 * big + .06 * mid_ + .07 * fine)[..., None]
    knee = np.where(y < 0, .58, .72); black = sm(knee + .10, knee - .10, z + .03 * mid_)
    col = mix(col, c('17110e') * np.ones(3), black * .94)
    col = mix(col, c('17110e'), sm(.775, .80, y) * sm(1.36, 1.30, z) * sm(.09, .06, x) * .9)     # the dock, under the tail
    # head: along the face from the poll
    a, b = np.array(BONES['head'][0]), np.array(BONES['head'][1]); f = (b - a) / np.linalg.norm(b - a)
    u = (pos - a) @ f; w = (y - a[1]) * f[2] - (z - a[2]) * f[1]; hd = (y < -.80) & (z > 1.2)
    col = mix(col, c('1d1512'), hd * sm(.27, .37, u) * .92)                                    # muzzle
    col = mix(col, c('2a1b14'), hd * sm(1.83, 1.89, z) * .7)                                   # ear tips
    star = hd * np.exp(-((u - .115 + .02 * mid_) / .034) ** 4 - (x / (.021 + .006 * mid_)) ** 4) * (w > .01)
    col = mix(col, c('d9d2c6'), star)
    rough = .56 + .05 * fine - .06 * sm(.3, .9, ao)
    eye = hit; de = np.sqrt((((pos * np.where(pos[..., :1] < 0, [-1, 1, 1], [1, 1, 1])) - eye) ** 2).sum(-1))
    col = mix(col, c('16100d'), sm(.036, .021, de) * .85)
    ball = sm(.0155, .0130, de); col = mix(col, c('120b07'), ball); rough = np.where(ball > .5, .10, rough)
    hoof = z < .092 + .006 * np.sin(y * 60)
    col = np.where(hoof[..., None], c('3b332b') * (1 + .16 * np.sin(np.arctan2(pos[..., 0] - np.sign(pos[..., 0]) * .15, .1) * 40 + 3 * fine) * .5 + .10 * n3(pos * [1, 1, 6], 40, 5))[..., None], col)
    rough = np.where(hoof, .50, rough)
    # tack
    lea = c('4f2f1b') * (1 + .16 * mid_ + .10 * n3(pos, 300, 8))[..., None]; lea = mix(lea, c('8a5c37'), sm(.75, 1, ao) * sm(1.46, 1.56, z) * .45)
    drk = c('2b1c13') * (1 + .15 * mid_ + .08 * fine)[..., None]
    stripe = np.abs((y - .005) / .275)
    clo = np.ones(pos.shape) * c('6e2a21'); clo = mix(clo, c('c4b294'), ((stripe > .70) & (stripe < .76)) | ((stripe > .84) & (stripe < .87))); clo = mix(clo, c('2c2723'), (stripe > .76) & (stripe < .84))
    clo = clo * (1 + .13 * np.sin(z * 900) * np.sin(y * 900) + .08 * mid_)[..., None]
    for i, (cc, rr) in enumerate(((lea, .50), (drk, .58), (clo, .95), (np.ones(pos.shape) * c('8d8a84') * (1 + .1 * mid_)[..., None], .38)), 1):
        k = kind == i; col = np.where(k[..., None], cc, col); rough = np.where(k, rr + .05 * mid_, rough)
    dust = sm(.45, .02, z) * .30 * (.7 + .5 * big); col = mix(col, c('8a7657'), dust)
    return np.clip(col * (.62 + .38 * ao)[..., None], 0, 1), np.stack([ao, np.clip(rough, .05, 1), (kind == 4) * .85], -1)


EYE = (-.990, 1.690)        # y, z; how far out is found on the shape


def bake(low, highs, work, size, kinds):
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 1
    mat = low.data.materials[0]; nt = mat.node_tree; tex = nt.nodes.new('ShaderNodeTexImage'); nt.nodes.active = tex
    res = {}
    def go(name, typ, samples=1, highs=None, **kw):
        im = bpy.data.images.new(name, size, size, float_buffer=True); im.colorspace_settings.name = 'Non-Color'; tex.image = im
        sc.cycles.samples = samples
        if highs: pick(low, *highs); bpy.context.view_layer.objects.active = low
        else: pick(low)
        bpy.ops.object.bake(type=typ, margin=12, use_selected_to_active=bool(highs), **kw)
        a = np.empty(size * size * 4, np.float32); im.pixels.foreach_get(a); res[name] = a.reshape(size, size, 4)[..., :3].astype(np.float32)
    go('pos', 'POSITION')
    go('nrmw', 'NORMAL', normal_space='OBJECT')
    for o in highs: o.hide_render = True        # they lie on the same skin and would shade it
    go('ao', 'AO', 24)
    for o in highs: o.hide_render = False
    go('normal', 'NORMAL', highs=highs, cage_extrusion=.012, max_ray_distance=.03, normal_space='TANGENT')
    return res


def build(path, work, out):
    from PIL import Image
    from scipy.ndimage import gaussian_filter
    bpy.ops.wm.read_factory_settings(use_empty=True)
    d = np.load(work + '/field.npy').astype(float)
    z = np.load(work + '/fine.npz')
    fine = mesh('fine', z['v'], z['f'])
    parts = [(KIND['coat'], mesh('coat', z['v'], z['f'], TRIS))]
    budget = dict(cloth=1500, leather=3200)
    highs = [fine]
    from scipy.ndimage import gaussian_filter as soft
    for i, (k, fld) in enumerate(tack(d)):
        fld = soft(np.clip(fld, -.03, .03), .8)
        n = budget[k]
        hi = surface(fld, 0, 'hi%d' % i); highs.append(hi)
        parts.append((KIND[k], surface(fld, n, 't%d' % i)))
        print('part', i, k, len(parts[-1][1].data.polygons))
    v, f, k = stirrups(); st = mesh('stir', v, f); st.data.polygons.foreach_set('use_smooth', [False] * len(f)); parts.append((k, st))
    v, f, k = straps(field(d)); so = mesh('straps', v, f); so.data.polygons.foreach_set('use_smooth', [x == KIND['metal'] for x in k]); parts.append((k, so))
    ids = []
    for k, o in parts:
        a = o.data.attributes.new('kind', 'INT', 'FACE'); vals = k if isinstance(k, list) else [k] * len(o.data.polygons); a.data.foreach_set('value', vals)
    low = parts[0][1]; pick(low, *[o for _, o in parts[1:]]); bpy.ops.object.join(); low.name = 'Horse'
    mat = bpy.data.materials.new('Horse'); mat.use_nodes = True; low.data.materials.clear(); low.data.materials.append(mat)
    pick(low); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=1.25, island_margin=.0025, area_weight=.3); bpy.ops.object.mode_set(mode='OBJECT')
    # which part each texel is: painted by triangle
    me = low.data; me.calc_loop_triangles(); fk = np.empty(len(me.polygons), int); me.attributes['kind'].data.foreach_get('value', fk)
    uv = np.empty(len(me.loops) * 2); me.uv_layers[0].data.foreach_get('uv', uv); uv = uv.reshape(-1, 2) * SIZE
    from PIL import ImageDraw
    im = Image.new('L', (SIZE, SIZE), 0); dr = ImageDraw.Draw(im)
    for w in (5, 0):
        for t in me.loop_triangles:
            q = [tuple(uv[l]) for l in t.loops]; c = int(fk[t.polygon_index])
            dr.polygon(q, fill=c); 
            if w: dr.line(q + q[:1], fill=c, width=w)
    kinds = np.asarray(im).astype(int)
    b = bake(low, highs, work, SIZE, kinds)
    fv = z['v']; near = fv[(np.linalg.norm(fv[:, 1:] - EYE, axis=1) < .020) & (fv[:, 0] > 0)]; eye = near[near[:, 0].argmax()] - [.004, 0, 0]; print('eye', eye)
    col, orm = paint(b['pos'], b['nrmw'], np.clip(b['ao'][..., 0], 0, 1), kinds, eye)
    # the coat's own lie of the hair, and leather's grain, in the relief
    h = np.where(kinds == 0, n3(b['pos'] * [1, .22, 1.6], 420, 21) * .30, n3(b['pos'], 330, 22) * .45); gx, gy = np.gradient(h, axis=1), np.gradient(h, axis=0)
    n = b['normal'] * 2 - 1; n[..., 0] -= np.clip(gx, -.3, .3) * .35; n[..., 1] -= np.clip(gy, -.3, .3) * .35; n[(np.linalg.norm(b['normal'], axis=-1) < .1) | (n[..., 2] < .45)] = [0, 0, 1]
    n[(kinds == 4)] = [0, 0, 1]; n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9
    for nm, a in (('T_Horse', col), ('T_Horse_Normal', n * .5 + .5), ('T_Horse_ORM', orm)):
        im = Image.fromarray((np.clip(a[::-1], 0, 1) * 255 + .5).astype('uint8'))
        (im.resize((SIZE // 2,) * 2, Image.LANCZOS) if 'ORM' in nm else im).save(out + '/' + nm + '.webp', quality=94, method=6)
    np.savez(work + '/bake.npz', pos=b['pos'], ao=b['ao'][..., 0], kinds=kinds.astype(np.uint8), nrm=b['normal'])
    hair_texture(out)
    for o in highs: bpy.data.objects.remove(o)
    rig(low, d, out)


def hair_texture(out):
    from PIL import Image
    r = np.random.default_rng(9); H, W = 512, 512; a = np.zeros((H, W)); c = np.zeros((H, W)); T = W // 4
    t = np.linspace(0, 1, H)
    for tile in range(4):
        for k in range(120):
            x0 = r.uniform(.08, .92); drift = r.normal(0, .07); end = r.uniform(.55, 1.0) if k > 24 else r.uniform(.25, .7); wv = r.uniform(0, 6); am = r.uniform(.004, .02)
            x = (x0 + (drift + (.5 - x0) * .25) * t ** 1.6 + am * np.sin(t * r.uniform(4, 9) + wv)) * T + tile * T; g = r.uniform(.55, 1.15)
            for row in range(int(end * H)):
                i = x[row]; w = 1.7 * (1 - .6 * (row / H / end) ** 2)
                lo, hi = int(np.floor(i - w)), int(np.ceil(i + w))
                for px in range(max(lo, tile * T + 1), min(hi + 1, (tile + 1) * T - 1)):
                    m = max(0, 1 - abs(px - i) / w)
                    if m > .12: a[row, px] = max(a[row, px], min(1, m * 1.8)); c[row, px] = c[row, px] * (1 - m) + g * m
    base = np.array([.105, .078, .062]); g = np.where(c > 0, c, .8)[..., None] * base * (1 + .8 * np.linspace(0, 1, H)[:, None, None] ** 2)
    Image.fromarray((np.clip(np.dstack([g, a]), 0, 1) * 255).astype('uint8'), 'RGBA').save(out + '/T_Horse_Hair.webp', lossless=True)


def rig(low, d, out):
    sc = bpy.context.scene
    arm = bpy.data.objects.new('Rig', bpy.data.armatures.new('Rig')); sc.collection.objects.link(arm); pick(arm); bpy.ops.object.mode_set(mode='EDIT')
    for n, (h, t, up) in BONES.items():
        b = arm.data.edit_bones.new(n); b.head, b.tail = h, t; b.roll = 0
        if up: b.parent = arm.data.edit_bones[up]
    bpy.ops.object.mode_set(mode='OBJECT')
    names = list(BONES); A = np.array([BONES[n][0] for n in names], float); B = np.array([BONES[n][1] for n in names], float)
    V, F, U = hair(d); hr = mesh('Hair', V, F); hr.data.uv_layers.new(name='UVMap').data.foreach_set('uv', np.array([U[i] for q in F for i in q]).ravel())
    m2 = bpy.data.materials.new('Hair'); hr.data.materials.append(m2)
    # weights: how near each bone, by region so no leg pulls the belly
    fk = np.zeros(len(low.data.vertices), int); a = np.empty(len(low.data.polygons), int); low.data.attributes['kind'].data.foreach_get('value', a)
    for p, k in zip(low.data.polygons, a):
        for i in p.vertices: fk[i] = max(fk[i], k)
    def weights(ob, kind):
        v = np.array([x.co for x in ob.data.vertices]); W = np.zeros((len(v), len(names)))
        size = np.array([dict(pelvis=.24, spine1=.25, spine2=.27, chest=.22, neck1=.17, neck2=.14, neck3=.11, head=.14, jaw=.06, root=-1).get(n, .05 if n[:3] == 'ear' else .07 if n[:4] == 'tail' else
                         {'shoulder': .13, 'arm': .11, 'fore': .07, 'thigh': .15, 'gaskin': .08}.get(n[:-1], .035)) for n in names])
        for j, n in enumerate(names):
            if size[j] < 0: continue
            ab = B[j] - A[j]; t = np.clip(((v - A[j]) @ ab) / (ab @ ab), 0, 1); r = np.linalg.norm(v - A[j] - t[:, None] * ab, axis=1) / size[j]
            if n[:-1] in ('shoulder', 'arm', 'thigh', 'fore', 'fcannon', 'fpastern', 'fhoof', 'gaskin', 'hcannon', 'hpastern', 'hhoof', 'ear'):
                r = r + np.where(v[:, 0] * (1 if n[-1] == 'L' else -1) < -.005, 9, 0) + sm(.06, 0, np.abs(v[:, 0])) * (1.2 if n[:-1] != 'ear' else 0)
            W[:, j] = np.exp(-(r * 1.55) ** 2 * 1.4) + 1e-7 / (1 + r)
        one = lambda n: names.index(n)
        def only(at, ns):
            k = [one(n) for n in ns]; w = W[at][:, k]; W[at] = 0; w = w / (w.sum(1, keepdims=True) + 1e-12); W[np.ix_(np.nonzero(at)[0], k)] = w
        x, y, zz = v.T
        # hooves and pasterns bend at their joints only
        for s, sg in (('L', 1), ('R', -1)):
            for pre, js in (('f', ('fore', 'fcannon', 'fpastern', 'fhoof')), ('h', ('gaskin', 'hcannon', 'hpastern', 'hhoof'))):
                front = pre == 'f'; js = [j + s for j in js]
                leg = (x * sg > .03) & (zz < (.80 if front else .84)) & ((y < -.2) if front else (y > .2))
                if ob.name == 'Hair': leg &= False
                kz, fz, cz = (.505, .205, .085) if front else (.60, .215, .085)
                a1 = sm(kz + .055, kz - .055, zz); a2 = sm(fz + .028, fz - .028, zz); a3 = sm(cz + .012, cz - .008, zz)
                w = np.stack([1 - a1, a1 * (1 - a2), a1 * a2 * (1 - a3), a1 * a2 * a3], 1); soft = sm(.80 if front else .84, .66 if front else .70, zz)[:, None]
                k = [one(j) for j in js]; i = np.nonzero(leg)[0]; W /= W.sum(1, keepdims=True) + 1e-12
                nw = np.zeros((len(i), len(names))); nw[:, k] = w[i]; W[i] = W[i] * (1 - soft[i]) + nw * soft[i]
        tk = kind > 0
        only(tk & (y > -.285) & (y < .4), ['spine2'])                       # the saddle is stiff
        if ob.name == 'Horse':
            only(tk & (zz > 1.36) & (y < -.79) & (np.abs(x) < .3), ['head'])
        only((y > .60), ['tail1', 'tail2', 'tail3', 'tail4']) if ob.name == 'Hair' else None
        if ob.name == 'Hair': only(y < -.30, ['neck1', 'neck2', 'neck3', 'head'])
        if ob.name == 'Horse':                      # skin slides: even the weights out where the body bends
            e = np.array([q.vertices[:] for q in ob.data.edges]); sl = (kind == 0) & (zz > .765) & ~((y < -.86) & (zz > 1.4)); W /= W.sum(1, keepdims=True)
            for _ in range(22):
                S_ = np.zeros_like(W); c_ = np.zeros(len(W)); np.add.at(S_, e[:, 0], W[e[:, 1]]); np.add.at(S_, e[:, 1], W[e[:, 0]]); np.add.at(c_, e.ravel(), 1)
                W[sl] = W[sl] * .4 + .6 * (S_ / np.maximum(c_, 1)[:, None])[sl]
            from scipy.spatial import cKDTree         # straps move with the skin under them
            t_ = tk & ~((y > -.285) & (y < .4) & (np.abs(x) > .0) & (zz > .98)) & ~((zz > 1.36) & (y < -.79)) & ~((np.abs(x) > .3) & (zz < 1.15)); c_ = np.nonzero(kind == 0)[0]
            W[t_] = W[c_[cKDTree(v[c_]).query(v[t_])[1]]]
        W[W < .02] = 0; o = np.argsort(-W, axis=1)[:, 4:]; np.put_along_axis(W, o, 0, 1); W /= W.sum(1, keepdims=True)
        for j, n in enumerate(names):
            i = np.nonzero(W[:, j])[0]
            if len(i):
                g = ob.vertex_groups.new(name=n)
                for q in i: g.add([int(q)], float(W[q, j]), 'REPLACE')
        ob.parent = arm; ob.modifiers.new('a', 'ARMATURE').object = arm
    # reins lie from head to hands: weights by place along them
    weights(low, fk); weights(hr, np.zeros(len(hr.data.vertices), int))
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(out) + '/../horse_work.blend') if os.environ.get('KEEP') else None
    low.data.attributes.remove(low.data.attributes['kind'])
    bpy.ops.export_scene.gltf(filepath=out + '/horse.glb', export_format='GLB', export_animations=False, export_materials='NONE', export_tangents=False, export_yup=True)
    for o in (low, hr): o.data.calc_loop_triangles(); print(o.name, len(o.data.loop_triangles), 'triangles')
